import Foundation

/// 有出門的一筆：收下的一顆，或作廢的一顆。
struct TripStep {
    var key: String
    /// 收下或作廢的時刻
    var time: Millis
    var minutes: Double
    var find: TripFind
    /// 作廢的只加路程，不會帶東西回來
    var isKept: Bool
}

/// 把番茄對上出門紀錄。每次紀錄變了都要重算，所以全部的番茄只走一遍，
/// 排序也只排有出門的那幾筆（最多 TripRule.ordersMax）。
struct TripLog {
    /// 有出門的，照時刻排；同一刻照編號，每台排出來才一樣
    private(set) var steps: [TripStep] = []
    /// 收下了但沒有出門紀錄的時刻，沒有排序
    private(set) var loose: [Millis] = []
    /// 最後收下的那顆（跟 Tribe.sortedBeans 的最後一顆同一個挑法）
    private(set) var newest: TripLast?

    init(_ state: AppState, orders: [String: String]) {
        for key in state.days.keys.sorted() {
            guard let day = state.days[key] else { continue }
            for bean in day.beans {
                add(bean, orders: orders)
            }
            for entry in day.voids {
                add(entry, orders: orders)
            }
        }
        steps.sort { left, right in
            left.time == right.time
                ? SyncJoin.precedes(left.key, right.key)
                : left.time < right.time
        }
    }

    private mutating func add(_ bean: Bean, orders: [String: String]) {
        if bean.keptAt >= newest?.time ?? -Double.infinity {
            newest = TripLast(key: Tribe.key(of: bean), time: bean.keptAt, end: nil)
        }
        guard let find = TripLog.find(bean.id, orders) else {
            loose.append(bean.keptAt)
            return
        }
        let step = TripStep(
            key: bean.id,
            time: bean.keptAt,
            minutes: Tribe.minutes(bean),
            find: find,
            isKept: true
        )
        steps.append(step)
    }

    private mutating func add(_ entry: VoidEntry, orders: [String: String]) {
        guard let find = TripLog.find(entry.id, orders) else { return }
        let step = TripStep(
            key: entry.id,
            time: entry.voidedAt,
            minutes: Double(entry.minute),
            find: find,
            isKept: false
        )
        steps.append(step)
    }

    /// 很舊的紀錄沒有編號，一定對不到。
    private static func find(_ id: String, _ orders: [String: String]) -> TripFind? {
        guard !id.isEmpty, let order = orders[id] else { return nil }
        return TripRule.finds[order]
    }
}

/// 照先後一筆一筆走：路程加到哪、帶回了什麼、每一顆怎麼樣。
struct TripWalk {
    /// 同一條路＝同一個地點帶同一樣工具，不分近處深處
    private struct Road: Hashable {
        var place: TripPlace
        var tool: TripTool
    }

    private(set) var found: [TripFind: Millis] = [:]
    private(set) var walked: [TripFind: Double] = [:]
    /// 收下的每一顆那一趟怎麼樣，鍵是番茄編號
    private(set) var ends: [String: TripEnd] = [:]
    /// 每個地點走熟了幾次
    private(set) var familiar: [TripPlace: Int] = [:]
    /// 最後一顆有出門、收下的
    private(set) var lastKept: Millis?
    private var camps: [Road: Int] = [:]

    init(_ steps: [TripStep]) {
        for step in steps {
            take(step)
        }
    }

    private mutating func take(_ step: TripStep) {
        let find = step.find
        if step.isKept {
            lastKept = step.time
        }
        // 兩台同時走同一樣，另一台先帶回來了：這一趟沒有新東西
        guard found[find] == nil else {
            if step.isKept {
                familiar[find.place, default: 0] += 1
                let times = familiar[find.place, default: 0]
                ends[step.key] = .familiar(find.place, times: times)
            }
            return
        }
        // 壞掉的分鐘（NaN、負的）當沒走
        let gone = walked[find, default: 0] + (step.minutes > 0 ? step.minutes : 0)
        if gone > 0 {
            walked[find] = gone
        }
        guard step.isKept else { return }
        let left = TripRule.minutes(find) - gone
        if left > 0 {
            let road = Road(place: find.place, tool: find.tool)
            camps[road, default: 0] += 1
            ends[step.key] = .camped(find, left: left, times: camps[road, default: 0])
        } else {
            found[find] = step.time
            walked[find] = nil
            ends[step.key] = .found(find)
        }
    }
}
