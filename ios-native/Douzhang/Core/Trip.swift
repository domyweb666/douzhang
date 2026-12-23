import Foundation

/// 村民出門的規則：走開了哪些格、帶回了什麼、現在問哪一題、這趟怎麼走。
/// 純函式，只讀不寫；全部從番茄、出門紀錄與地塊重新算，所以同步、匯入、刪掉一顆之後自然是對的。
enum Trip {
    /// sheet 是整理過的（TripJoin.settled），plots 是 TribeBook.plots（已清理過）。
    /// draft 是還沒出過門時先拿來畫的地圖種子。
    static func snapshot(
        _ state: AppState,
        sheet: TripSheet,
        plots: [Int: TribePlot],
        draft: UInt32,
        target: LandSpot? = nil,
        now: Millis
    ) -> TripSnapshot {
        let base = TripNow(state, sheet: sheet, draft: draft, now: now)
        let walk = base.walk
        let goal = walk.usable(target)
        let next = goal.flatMap { walk.next(to: $0) }
        return TripSnapshot(
            map: walk.map,
            open: walk.open,
            edge: walk.edge,
            signs: walk.signs(base.gear),
            trips: walk.trips,
            stand: walk.stand,
            target: goal,
            next: next,
            far: next.flatMap { spot in goal.map { spot.gap($0) + 1 } },
            isDone: base.isDone,
            found: walk.found,
            made: base.made,
            items: base.items.map(\.item),
            fresh: base.fresh,
            people: TribeLand.people(plots) + base.gains.folk + base.gear.folk,
            tales: base.gains.tales,
            ask: base.ask,
            last: base.last
        )
    }

    /// 出發那一刻排好這趟。地圖走完、東西也都帶回來了回 nil。
    /// 在假的狀態上一步一步走，所以走到一半看得到的新動靜、腳印都算數。
    /// 不管這顆多長都排滿：出發時還不知道會不會延長，收下時照實際分鐘走前面幾步。
    /// 排好的只進出門紀錄，不進 TripSnapshot：收下之前畫面不能知道。
    static func depart(
        _ state: AppState,
        sheet: TripSheet,
        draft: UInt32,
        target: LandSpot?,
        using dice: inout some RandomNumberGenerator
    ) -> TripOrder? {
        let base = TripNow(state, sheet: sheet, draft: draft, now: 0)
        var walk = base.walk
        let gear = base.gear
        guard let first = step(walk, gear, target, &dice) else {
            // 兩台各走各的，地圖走完了可能還有沒抽到的：回走過的地方帶
            guard let gift = draw(walk, bio: .meadow, using: &dice) else { return nil }
            return TripOrder(legs: [[walk.stand]], gift: gift, wheel: gear.wheel)
        }
        let gift = draw(walk, bio: walk.map.tiles[first]?.bio ?? .meadow, using: &dice)
        var legs: [[LandSpot]] = []
        var spot: LandSpot? = first
        var hasSailed = false
        while let here = spot, legs.count < LandRule.legsMax {
            walk.enter(here)
            var leg = [here]
            let isRiver = walk.map.tiles[here]?.bio == .river
            let canSail = gear.boat && isRiver && !hasSailed
            if canSail, let down = walk.downstream(from: here, using: &dice) {
                walk.enter(down)
                leg.append(down)
                hasSailed = true
            }
            legs.append(leg)
            spot = step(walk, gear, target, &dice)
        }
        return TripOrder(legs: legs, gift: gift, wheel: gear.wheel)
    }

    /// 目標走到了就改成自己挑。
    private static func step(
        _ walk: LandWalk,
        _ gear: LandGear,
        _ target: LandSpot?,
        _ dice: inout some RandomNumberGenerator
    ) -> LandSpot? {
        if let goal = walk.usable(target) {
            return walk.next(to: goal)
        }
        return walk.wander(gear, using: &dice)
    }

    /// 這趟要不要送一樣隨機的。一定有的：第一趟、連兩趟沒發現、剩的格子快不夠送。
    /// 先從第一格的地形抽，那裡抽完了才從別的地形抽。
    private static func draw(
        _ walk: LandWalk,
        bio: LandBio,
        using dice: inout some RandomNumberGenerator
    ) -> TripFind? {
        let left = TripRule.loose.filter { walk.found[$0] == nil }
        let isFirst = walk.trips == 0
        let isLucky = Int.random(in: 0 ..< TripRule.luck, using: &dice) == 0
        let isRushed = left.count * TripRule.rush >= walk.fogCount
        guard isFirst || isLucky || isRushed || walk.dry >= TripRule.dryMax else { return nil }
        let near = left.filter { find in
            isFirst ? TripRule.starters.contains(find) : find.place == bio.place
        }
        return (near.isEmpty ? left : near).randomElement(using: &dice)
    }
}

/// 照紀錄算到現在的樣子。畫面與出發都從這裡開始，兩邊看到的才會一樣。
private struct TripNow {
    let walk: LandWalk
    let gains: TripGains
    let made: [MixKind: Millis]
    let gear: LandGear
    /// 手上有的，營火在最前，照拿到的先後
    let items: [TripGot]
    let isDone: Bool
    let last: TripLast?
    let ask: Int?

    init(_ state: AppState, sheet: TripSheet, draft: UInt32, now: Millis) {
        let log = TripLog(state, orders: sheet.orders)
        let walk = LandWalk(map: LandMaker.map(sheet.land?.seed ?? draft), steps: log.steps)
        let gains = TripAsk.gains(sheet.answers)
        let raw = TripNow.raw(walk, gains)
        let made = MixRule.made(sheet.mixes, from: raw.map(\.item))
        let mixed = MixKind.allCases.compactMap { kind in
            made[kind].map { TripGot(item: .made(kind), time: $0) }
        }
        let isDone = walk.edge.isEmpty
            && TripRule.loose.allSatisfy { walk.found[$0] != nil }
        self.walk = walk
        self.gains = gains
        self.made = made
        gear = LandGear(made: Set(made.keys), hints: gains.hints)
        items = (raw + mixed).stableSorted { $0.time }
        self.isDone = isDone
        last = log.newest.map { newest in
            TripLast(key: newest.key, time: newest.time, end: walk.ends[newest.key])
        }
        // 走完之後不再記出門，但收下的照樣算走過一趟，不然剩的題目永遠等不到
        let newest = isDone ? log.newest?.time : nil
        ask = TripAsk.next(
            sheet.answers,
            trips: walk.kept,
            lastTrip: [walk.lastKept, newest].compactMap { $0 }.max(),
            now: now
        )
    }

    /// 最後一趟之後才到手的。
    var fresh: Set<TripItem> {
        guard let since = walk.lastWalked else { return [] }
        return Set(items.filter { $0.time >= since }.map(\.item))
    }

    /// 營火、帶回來的、回答得到的。營火一開始就有，排在最前。
    private static func raw(_ walk: LandWalk, _ gains: TripGains) -> [TripGot] {
        let finds = walk.finds.map { find in
            TripGot(item: .find(find), time: walk.found[find] ?? 0)
        }
        return [TripGot(item: .fire, time: -.infinity)] + finds + gains.keeps
    }
}
