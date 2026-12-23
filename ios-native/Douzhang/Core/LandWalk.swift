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
    private(set) var lastWalked: Millis?
    /// 收下的每一顆那一趟怎麼樣，鍵是番茄編號
    private(set) var ends: [String: TripEnd] = [:]
    /// 留到下一趟的分鐘
    private var carry = 0.0
    /// 固定的發現在哪幾格，照順序
    private let goals: [LandSpot]

    init(map: LandMap) {
        self.map = map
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

    init(map: LandMap, steps: [TripStep]) {
        self.init(map: map)
        for step in steps {
            take(step)
        }
    }

    /// 還沒走開的有幾格
    var fogCount: Int {
        max(0, map.tiles.count - 1 - open.count)
    }

    // MARK: 一趟

    private mutating func take(_ step: TripStep) {
        // 壞掉的分鐘（NaN、負的）當沒走
        let minutes = carry + (step.minutes > 0 ? step.minutes : 0)
        guard step.isKept else {
            carry = minutes
            return
        }
        kept += 1
        lastKept = step.time
        let count = LandRule.steps(minutes: minutes)
        guard count > 0 else {
            carry = minutes
            ends[step.key] = .camped(minutes: minutes)
            return
        }
        carry = 0
        trips += 1
        lastWalked = step.time
        let isLonger = step.order.wheel && count > 1
        let legs = step.order.legs.prefix(isLonger ? count + 1 : count)
        var stops: [LandStop] = []
        for spot in legs.joined() {
            if let stop = enter(spot, time: step.time, key: step.key) {
                stops.append(stop)
            }
        }
        if let gift = step.order.gift {
            give(gift, step: step, to: &stops)
        }
        dry = stops.contains { $0.find != nil } ? 0 : dry + 1
        ends[step.key] = .walked(stops)
    }

    /// 走開一格。家、開過的、還沒做的地區都略過（nil）。
    @discardableResult
    mutating func enter(_ spot: LandSpot, time: Millis = 0, key: String = "") -> LandStop? {
        guard spot != .home, open[spot] == nil, let tile = map.tiles[spot] else { return nil }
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
    /// 放在第一個沒發現也不是平地的那格。走的都是另一台走過的，就放在走過的那格，不然這一樣會不見。
    private mutating func give(_ gift: TripFind, step: TripStep, to stops: inout [LandStop]) {
        guard found[gift] == nil else { return }
        let hasFind = stops.contains { $0.find != nil }
        let held = Set([TripItem.fire] + finds.map { TripItem.find($0) })
        guard !hasFind || (trips == 1 && !MixRule.canMix(held)) else { return }
        if stops.isEmpty {
            let spots = step.order.legs.flatMap { $0 }
            guard let spot = spots.first(where: { open[$0] != nil }),
                  let tile = map.tiles[spot] else { return }
            var stop = blank(spot, tile, time: step.time, key: step.key)
            stop.find = gift
            stops = [stop]
        } else {
            let empty = stops.firstIndex { $0.find == nil && !$0.isBase }
            guard let index = empty ?? stops.firstIndex(where: { $0.find == nil }) else { return }
            stops[index].find = gift
            open[stops[index].spot] = stops[index]
        }
        bring(gift, time: step.time)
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

    private mutating func widen(_ spot: LandSpot) {
        let sides = spot.around.filter { side in
            side != .home && open[side] == nil && map.tiles[side] != nil
        }
        edge.formUnion(sides)
    }

    // MARK: 腳印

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
