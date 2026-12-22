import Foundation

/// 村民出門探險的規則：帶回了什麼、走到哪、幾個人、現在問哪一題、下一趟去哪。
/// 純函式，只讀不寫；全部從番茄、出門紀錄與地塊重新算，所以同步、匯入、刪掉一顆之後自然是對的。
enum Trip {
    /// sheet 是整理過的（TripJoin.settled），plots 是 TribeBook.plots（已清理過）。
    static func snapshot(
        _ state: AppState,
        sheet: TripSheet,
        plots: [Int: TribePlot],
        chosen: TripFind?,
        now: Millis
    ) -> TripSnapshot {
        let log = TripLog(state, orders: sheet.orders)
        let walk = TripWalk(log.steps)
        let gains = TripAsk.gains(sheet.answers)
        var shot = TripSnapshot(
            found: walk.found,
            walked: walk.walked,
            tools: tools(hasFire: log.newest != nil, gains: gains),
            people: TribeLand.people(plots) + gains.folk,
            keeps: gains.keeps,
            hints: gains.hints,
            tales: gains.tales,
            ask: nil,
            last: nil,
            plan: nil
        )
        shot.plan = TripPlan.next(shot, chosen: chosen)
        let idle = shot.plan == nil ? idleTrips(log, walk) : []
        shot.last = last(log, walk, idle: idle, place: chosen?.place ?? .river)
        let trips = [walk.lastKept, idle.max()].compactMap { $0 }
        shot.ask = TripAsk.next(sheet.answers, lastTrip: trips.max(), now: now)
        return shot
    }

    /// 擺出來的、而且現在真的有的：帶它回來的那顆刪掉之後就不畫。照擺的順序。
    static func shown(_ shelf: [String], in shot: TripSnapshot) -> [TripItem] {
        let items = shelf.compactMap { TripRule.items[$0] }.filter { item -> Bool in
            switch item {
            case let .find(find): shot.found[find] != nil
            case let .keep(keep): shot.keeps.contains(keep)
            }
        }
        return Array(items.prefix(TripRule.shelfMax))
    }

    /// 照 TripTool 的順序。有火（收過一顆）就有火把。
    private static func tools(hasFire: Bool, gains: TripGains) -> [TripTool] {
        TripTool.allCases.filter { tool -> Bool in
            switch tool {
            case .bare: true
            case .torch: hasFire
            case .blade, .jar: gains.tools.contains(tool)
            }
        }
    }

    /// 沒有路可去時不記出門，但那幾顆還是走了熟路：最後一次帶東西回來之後、沒有紀錄的都算。
    /// 不算的話，看完了或在等人變多的人就再也等不到下一題提問。
    private static func idleTrips(_ log: TripLog, _ walk: TripWalk) -> [Millis] {
        guard let lastFound = walk.found.values.max() else { return [] }
        return log.loose.filter { $0 > lastFound }
    }

    private static func last(
        _ log: TripLog,
        _ walk: TripWalk,
        idle: [Millis],
        place: TripPlace
    ) -> TripLast? {
        guard var last = log.newest else { return nil }
        if let end = walk.ends[last.key] {
            last.end = end
        } else if !idle.isEmpty {
            let times = walk.familiar[place, default: 0] + idle.count
            last.end = .familiar(place, times: times)
        }
        return last
    }
}
