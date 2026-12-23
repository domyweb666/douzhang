import Foundation

/// 有出門的一筆：收下的一顆，或作廢的一顆。
struct TripStep {
    var key: String
    /// 收下或作廢的時刻
    var time: Millis
    var minutes: Double
    var order: TripOrder
    /// 作廢的不走格，分鐘留到下一趟
    var isKept: Bool
}

/// 拿回來的一樣客人的東西。
struct LandGoody: Equatable {
    var guest: TripGuest
    var time: Millis
}

/// 照收下的先後一趟一趟走：開了哪些格、帶回了什麼、每一顆怎麼樣。純函式，同樣的紀錄結果一定一樣。
/// 出發時也拿它往下模擬（Trip.depart），所以走一格的規則只有這一份。
struct LandWalk {
    let map: LandMap
    /// 走開的格子，不含家
    private(set) var open: [LandSpot: LandStop] = [:]
    /// 跟走開的（含家）相鄰、還沒開的
    private(set) var edge: Set<LandSpot> = []
    /// 腳印指過、還沒走到的
    private(set) var pointed: Set<LandSpot> = []
    /// 最後走到哪
    private(set) var stand = LandSpot.home
    /// 帶回來的，照先後
    private(set) var finds: [TripFind] = []
    private(set) var found: [TripFind: Millis] = [:]
    /// 走了幾趟（紮營的不算）、連續幾趟沒發現
    private(set) var trips = 0
    private(set) var dry = 0
    /// 收下幾顆有出門的（紮營也算）
    private(set) var kept = 0
    private(set) var lastKept: Millis?
    /// 最後收下、有出門的那顆的編號（紮營也算）
    private(set) var lastKey: String?
    /// 走了的每一趟收下的時刻
    private(set) var walked: [Millis] = []
    /// 東西到齊、霧散光各是第幾趟
    private(set) var fullAt: Int?
    private(set) var clearAt: Int?
    /// 招待過、東西還沒拿回來的，先招待的在前
    private(set) var news: [LandNews]
    /// 客人的東西拿回來的時刻，照先後
    private(set) var goodies: [LandGoody] = []
    /// 走了的每一趟搬得動幾份，鍵是番茄編號
    private(set) var hauls: [String: Int] = [:]
    /// 吃掉幾份乾糧
    private(set) var eaten = 0
    /// 收下的每一顆那一趟怎麼樣，鍵是番茄編號
    private(set) var ends: [String: TripEnd] = [:]
    /// 留到下一趟的分鐘
    private var carry = 0.0
    /// 固定的發現在哪幾格，照順序
    private let goals: [LandSpot]

    init(map: LandMap, news: [LandNews] = []) {
        self.map = map
        self.news = news
        goals = map.tiles
            .filter { tile -> Bool in
                if case .find = tile.value.kind {
                    return true
                }
                return false
            }
            .keys
            .sorted { $0.isBefore($1) }
        widen(.home)
    }

    init(map: LandMap, steps: [TripStep], news: [LandNews] = []) {
        self.init(map: map, news: news)
        for step in steps {
            take(step)
        }
    }

    /// 這一刻之後才招待的先不看（另一台的時鐘比較快）：現在出發拿不到，會白跑。
    mutating func forget(after now: Millis) {
        news.removeAll { $0.time > now }
    }

    /// 還沒走開的有幾格
    var fogCount: Int {
        max(0, map.tiles.count - 1 - open.count)
    }

    var lastWalked: Millis? {
        walked.last
    }

    /// 亮著的格子。同一格有兩位的，先招待的那位在前。
    var lit: [LandSpot: TripGuest] {
        var found: [LandSpot: TripGuest] = [:]
        for item in news where open[item.spot] != nil && found[item.spot] == nil {
            found[item.spot] = item.guest
        }
        return found
    }
}

// MARK: 一趟

extension LandWalk {
    private mutating func take(_ step: TripStep) {
        // 壞掉的分鐘（NaN、負的）當沒走
        let minutes = carry + (step.minutes > 0 ? step.minutes : 0)
        guard step.isKept else {
            carry = minutes
            return
        }
        kept += 1
        lastKept = step.time
        lastKey = step.key
        let count = LandRule.steps(minutes: minutes)
        guard count > 0 else {
            carry = minutes
            ends[step.key] = .camped(minutes: minutes)
            return
        }
        carry = 0
        trips += 1
        walked.append(step.time)
        hauls[step.key] = step.order.haul
        if LandRule.eats(step.order, steps: count) {
            eaten += 1
        }
        ends[step.key] = travel(step, count: count + LandRule.more(step.order, steps: count))
        if fullAt == nil, found.count == TripFind.all.count {
            fullAt = trips
        }
        if clearAt == nil, edge.isEmpty {
            clearAt = trips
        }
    }

    /// 真的走 count 步。
    private mutating func travel(_ step: TripStep, count: Int) -> TripEnd {
        guard !step.order.legs.isEmpty else {
            dry += 1
            return .hauled
        }
        var stops: [LandStop] = []
        for spot in step.order.legs.prefix(count).joined() {
            if let stop = enter(spot, time: step.time, key: step.key) {
                stops.append(stop)
            }
        }
        if let gift = step.order.gift {
            give(gift, step: step, to: &stops)
        }
        if let team = step.order.team, let stop = lead(team, step: step) {
            stops.append(stop)
        }
        dry = stops.contains { $0.find != nil } ? 0 : dry + 1
        return .walked(stops)
    }

    /// 走開一格。家、還沒做的地區略過（nil）；開過的只有亮著時才去拿東西，不然也略過。
    @discardableResult
    mutating func enter(_ spot: LandSpot, time: Millis = 0, key: String = "") -> LandStop? {
        guard spot != .home, let tile = map.tiles[spot] else { return nil }
        guard open[spot] == nil else {
            return fetch(spot, tile, time: time, key: key)
        }
        var stop = blank(spot, tile, time: time, key: key)
        open[spot] = stop
        edge.remove(spot)
        pointed.remove(spot)
        widen(spot)
        stand = spot
        switch tile.kind {
        case let .find(find):
            // 同一樣已經從別的地方帶回來了（兩台換過地圖才會有）：這格當風景
            if found[find] == nil {
                stop.find = find
                bring(find, time: time)
            }
        case .base:
            stop.isBase = true
        case .track:
            stop.way = way(from: spot)
        case .home, .sight:
            break
        }
        open[spot] = stop
        return stop
    }

    /// 出發時抽的那一樣：開到固定的發現就不算，留在池子裡。
    /// 第一趟例外：手上還湊不成東西就照送，第一次休息一定有東西可湊。
    /// 放在第一個沒發現也不是平地的那格。走的都是另一台走過的、這趟都在拿客人的東西，
    /// 就放在走過的一格，不然這一樣會不見。
    private mutating func give(_ gift: TripFind, step: TripStep, to stops: inout [LandStop]) {
        guard found[gift] == nil else { return }
        let hasFind = stops.contains { $0.find != nil }
        let held = Set([TripItem.fire] + finds.map { TripItem.find($0) })
        guard !hasFind || (trips == 1 && !MixRule.canMix(held)) else { return }
        let isFree = { (stop: LandStop) in stop.find == nil && stop.guest == nil }
        let empty = stops.firstIndex { isFree($0) && !$0.isBase }
        if let index = empty ?? stops.firstIndex(where: isFree) {
            stops[index].find = gift
            open[stops[index].spot] = stops[index]
        } else {
            guard !hasFind, let spot = spare(step.order, besides: stops),
                  let tile = map.tiles[spot] else { return }
            var stop = blank(spot, tile, time: step.time, key: step.key)
            stop.find = gift
            stops.append(stop)
        }
        bring(gift, time: step.time)
    }

    /// 走過的一格：先看這趟排的，再看離北邊近的、上面沒有東西的。
    private func spare(_ order: TripOrder, besides stops: [LandStop]) -> LandSpot? {
        let taken = Set(stops.map(\.spot))
        let planned = order.legs.joined().first { open[$0] != nil && !taken.contains($0) }
        return planned ?? open.keys.sorted { $0.isBefore($1) }.first { spot in
            open[spot]?.find == nil && !taken.contains(spot)
        }
    }

    private func blank(
        _ spot: LandSpot,
        _ tile: LandTile,
        time: Millis,
        key: String
    ) -> LandStop {
        LandStop(spot: spot, bio: tile.bio, trip: trips, time: time, key: key, roll: tile.roll)
    }

    private mutating func bring(_ find: TripFind, time: Millis) {
        found[find] = time
        finds.append(find)
    }

    /// 走過的路，一步就到。同一格有兩位的，先拿先招待的那位。
    private mutating func fetch(
        _ spot: LandSpot,
        _ tile: LandTile,
        time: Millis,
        key: String
    ) -> LandStop? {
        let first = news.firstIndex { $0.spot == spot && $0.time <= time }
        guard let index = first else { return nil }
        let guest = news.remove(at: index).guest
        var stop = blank(spot, tile, time: time, key: key)
        stop.guest = guest
        goodies.append(LandGoody(guest: guest, time: time))
        stand = spot
        return stop
    }

    /// 另一隊走開一格。村民自己停在哪不受影響。
    private mutating func lead(_ spot: LandSpot, step: TripStep) -> LandStop? {
        let back = stand
        guard open[spot] == nil,
              var stop = enter(spot, time: step.time, key: step.key) else { return nil }
        stand = back
        stop.isTeam = true
        stop.isThird = CrewRule.isThird(trip: trips, haul: step.order.haul)
        open[spot] = stop
        return stop
    }

    private mutating func widen(_ spot: LandSpot) {
        let sides = spot.around.filter { side in
            side != .home && open[side] == nil && map.tiles[side] != nil
        }
        edge.formUnion(sides)
    }

    /// 走到那格時最近的固定發現在哪個方向；都找完了是 nil。
    private mutating func way(from spot: LandSpot) -> LandWay? {
        let left = goals.filter { open[$0] == nil }
        guard let goal = left.min(by: { spot.gap($0) < spot.gap($1) }) else { return nil }
        pointed.insert(goal)
        let east = goal.x - spot.x
        let south = goal.y - spot.y
        return LandWay(
            east: abs(east) * 2 >= abs(south) ? east.signum() : 0,
            south: abs(south) * 2 >= abs(east) ? south.signum() : 0,
            near: spot.gap(goal) <= LandRule.nearWay
        )
    }
}
