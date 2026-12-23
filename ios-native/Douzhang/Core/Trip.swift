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
        let base = TripNow(state, sheet: sheet, plots: plots, draft: draft)
        let walk = base.walk
        let goal = walk.usable(target)
        let next = goal.flatMap { walk.next(to: $0) }
        let signs = walk.signs(base.gear)
        let newest = base.newest
        // 走完之後部落關著時收下的沒有出門，但照樣算走過一趟，不然剩的題目永遠等不到
        let later = base.isDone ? newest?.time : nil
        let shot = TripSnapshot(
            map: walk.map,
            open: walk.open,
            edge: walk.edge,
            signs: signs,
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
            people: base.people,
            tales: base.gains.tales,
            ask: TripAsk.next(
                sheet.answers,
                trips: walk.kept,
                lastTrip: [walk.lastKept, later].compactMap { $0 }.max(),
                now: now
            )
        )
        return settled(shot, base, newest: newest, hauls: Tribe.hauls(state, asked: walk.hauls))
    }

    /// 以前地圖多搬回來的物資：標籤 → 份數。地圖收起來之後（2026-12-24）部落只跟地圖拿這一個數字。
    /// 算法跟 snapshot 的 hauled 那一欄一樣：整份走一遍、只取這一欄。每一趟搬得動幾份是出門那一刻
    /// 寫在那一趟裡的，所以地圖的建築被拆掉、據點不算了，這個數字都不變。沒出過門就不用走。
    static func hauled(
        _ state: AppState,
        sheet: TripSheet,
        plots: [Int: TribePlot]
    ) -> [String: Int] {
        guard !sheet.orders.isEmpty else { return [:] }
        let base = TripNow(state, sheet: sheet, plots: plots, draft: 0)
        return Tribe.hauls(state, asked: base.walk.hauls).byType
    }

    /// 部落接上地圖的那幾欄。
    private static func settled(
        _ shot: TripSnapshot,
        _ base: TripNow,
        newest: TripLast?,
        hauls: TribeHauls
    ) -> TripSnapshot {
        var next = shot
        next.went = base.walk.lastKey
        next.camps = base.camps
        next.crafts = base.crafts
        next.guests = base.guests()
        next.news = base.walk.lit
        next.goodies = base.walk.goodies.map(\.guest)
        next.hosted = base.ledger.hosts.count
        next.hasFood = base.hasFood
        next.eaten = base.walk.eaten
        next.haul = CrewRule.haul(people: base.people, crafts: base.crafts)
        next.matches = base.matches(shot.signs)
        next.spent = base.ledger.spent
        next.hauled = hauls.byType
        next.deeds = base.deeds
        guard var last = newest else { return next }
        last.end = base.walk.ends[last.key]
        last.haul = hauls.byBean[last.key] ?? 0
        switch last.end {
        case .walked?, .hauled?: last.came = base.guests(onlyNew: true).first
        case .camped?, nil: break
        }
        next.last = last
        return next
    }

    /// 出發那一刻排好這趟。在假的狀態上一步一步走，所以走到一半看得到的新動靜、腳印都算數。
    /// 不管這顆多長都排滿：出發時還不知道會不會延長，收下時照實際分鐘走前面幾步。
    /// 出發時有的本事寫進這趟，之後買了、拆了都不影響它。
    /// 排好的只進出門紀錄，不進 TripSnapshot：收下之前畫面不能知道。
    static func depart(
        _ state: AppState,
        sheet: TripSheet,
        plots: [Int: TribePlot] = [:],
        draft: UInt32,
        target: LandSpot?,
        now: Millis = .infinity,
        using dice: inout some RandomNumberGenerator
    ) -> TripOrder {
        let base = TripNow(state, sheet: sheet, plots: plots, draft: draft)
        var order = path(base, target: target, now: now, using: &dice)
        order.wheel = base.gear.wheel
        order.haul = CrewRule.haul(people: base.people, crafts: base.crafts)
        // 只有一步可走就不帶：多的那一步用不到，乾糧留著
        order.hasFood = base.hasFood && order.legs.count > 1
        if let first = order.legs.first?.first {
            order.isNear = base.camps.contains { spot, level in
                level == CampRule.levels.upperBound && spot.gap(first) <= CampRule.near
            }
        }
        order.team = team(base, avoiding: order.legs)
        return order
    }

    /// 走哪幾格、抽到什麼。沒有地方走、東西也都帶回來了，就是空的一趟：只搬東西。
    private static func path(
        _ base: TripNow,
        target: LandSpot?,
        now: Millis,
        using dice: inout some RandomNumberGenerator
    ) -> TripOrder {
        var walk = base.walk
        walk.forget(after: now)
        let gear = base.gear
        guard let first = step(walk, gear, target, &dice) else {
            // 兩台各走各的，地圖走完了可能還有沒抽到的：回走過的地方帶
            guard let gift = draw(base, bio: .meadow, using: &dice) else {
                return TripOrder(legs: [])
            }
            return TripOrder(legs: [[walk.stand]], gift: gift)
        }
        let gift = draw(base, bio: walk.map.tiles[first]?.bio ?? .meadow, using: &dice)
        var legs: [[LandSpot]] = []
        var spot: LandSpot? = first
        var hasSailed = false
        while let here = spot, legs.count < LandRule.legsMax {
            let isFog = walk.open[here] == nil
            // 時刻給無限大：已經招待過的都拿得到
            walk.enter(here, time: .infinity)
            var leg = [here]
            let isRiver = isFog && walk.map.tiles[here]?.bio == .river
            let canSail = gear.boat && isRiver && !hasSailed
            if canSail, let down = walk.downstream(from: here, using: &dice) {
                walk.enter(down, time: .infinity)
                leg.append(down)
                hasSailed = true
            }
            legs.append(leg)
            spot = step(walk, gear, target, &dice)
        }
        return TripOrder(legs: legs, gift: gift)
    }

    /// 目標走到了就改成自己挑；沒有霧了就去拿客人說的東西，先招待的先去。
    private static func step(
        _ walk: LandWalk,
        _ gear: LandGear,
        _ target: LandSpot?,
        _ dice: inout some RandomNumberGenerator
    ) -> LandSpot? {
        if let goal = walk.usable(target) {
            return walk.next(to: goal)
        }
        return walk.wander(gear, using: &dice) ?? walk.nextNews
    }

    /// 另一隊自己走開的那格：離最後改建的據點最近的，一樣近時有動靜的優先。
    /// 避開這趟排好的每一格，不管最後走不走得到：隊伍要真的多走一格。
    private static func team(_ base: TripNow, avoiding legs: [[LandSpot]]) -> LandSpot? {
        guard CrewRule.hasTeam(people: base.people, trip: base.walk.trips + 1) else { return nil }
        let signs = base.walk.signs(base.gear)
        let from = base.base
        func rank(_ spot: LandSpot) -> Int {
            spot.gap(from) * 2 + (signs[spot] == nil ? 1 : 0)
        }
        return base.walk.edge
            .subtracting(legs.joined())
            .sorted { $0.isBefore($1) }
            .min { rank($0) < rank($1) }
    }

    /// 這趟要不要送一樣隨機的。一定有的：第一趟、連兩趟沒發現、剩的格子快不夠送。
    /// 先從第一格的地形抽，那裡抽完了才從別的地形抽。
    private static func draw(
        _ base: TripNow,
        bio: LandBio,
        using dice: inout some RandomNumberGenerator
    ) -> TripFind? {
        let walk = base.walk
        let luck = base.crafts.contains(.coop) ? TripRule.coopLuck : TripRule.luck
        let left = TripRule.loose.filter { walk.found[$0] == nil }
        let isFirst = walk.trips == 0
        let isLucky = Int.random(in: 0 ..< luck, using: &dice) == 0
        let isRushed = left.count * TripRule.rush >= walk.fogCount
        guard isFirst || isLucky || isRushed || walk.dry >= TripRule.dryMax else { return nil }
        let near = left.filter { find in
            isFirst ? TripRule.starters.contains(find) : find.place == bio.place
        }
        return (near.isEmpty ? left : near).randomElement(using: &dice)
    }
}
