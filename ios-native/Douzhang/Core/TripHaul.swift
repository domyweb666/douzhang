import Foundation

/// 暫時：新的算法
enum TripHaul {
    static func byType(_ state: AppState, sheet: TripSheet) -> [String: Int] {
        guard !sheet.orders.isEmpty else { return [:] }
        var asked: [String: Int] = [:]
        var carry = 0.0
        for step in TripLog(state, orders: sheet.orders).steps {
            let minutes = carry + (step.minutes > 0 ? step.minutes : 0)
            guard step.isKept, TribeRule.whole(minutes) >= 10 else {
                carry = minutes
                continue
            }
            carry = 0
            asked[step.key] = step.order.haul
        }
        return Tribe.hauls(state, asked: asked).byType
    }
}
