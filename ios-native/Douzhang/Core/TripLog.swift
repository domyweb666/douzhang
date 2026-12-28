import Foundation

/// 有出門的一筆：收下的一顆，或作廢的一顆。
struct TripStep {
    var key: String
    /// 收下或作廢的時刻
    var time: Millis
    var minutes: Double
    var order: TripOrder
    /// 作廢的不搬東西，分鐘留到下一趟
    var isKept: Bool
}

/// 把番茄對上出門紀錄。每次紀錄變了都要重算，所以全部的番茄只走一遍，
/// 排序也只排有出門的那幾筆（最多 TripRule.ordersMax）。
struct TripLog {
    /// 有出門的，照時刻排；同一刻照編號，每台排出來才一樣
    private(set) var steps: [TripStep] = []

    init(_ state: AppState, orders: [String: TripOrder]) {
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

    private mutating func add(_ bean: Bean, orders: [String: TripOrder]) {
        // 很舊的紀錄沒有編號，一定對不到
        guard !bean.id.isEmpty, let order = orders[bean.id] else { return }
        let step = TripStep(
            key: bean.id,
            time: bean.keptAt,
            minutes: Tribe.minutes(bean),
            order: order,
            isKept: true
        )
        steps.append(step)
    }

    private mutating func add(_ entry: VoidEntry, orders: [String: TripOrder]) {
        guard !entry.id.isEmpty, let order = orders[entry.id] else { return }
        let step = TripStep(
            key: entry.id,
            time: entry.voidedAt,
            minutes: Double(entry.minute),
            order: order,
            isKept: false
        )
        steps.append(step)
    }
}
