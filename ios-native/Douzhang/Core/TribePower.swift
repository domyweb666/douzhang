import Foundation

/// 神力：每分鐘 1 點，記在那顆的標籤上；一天有上限。作廢的不給也不扣（根本不在 beans 裡）。
extension Tribe {
    /// 每個標籤累計多少神力。哪一天看那顆歸在 days 的哪一格，同一天照收下時刻排。
    static func powerByType(_ state: AppState) -> [String: Double] {
        var power: [String: Double] = [:]
        for key in state.days.keys.sorted() {
            let beans = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = minutes(bean)
                power[owner(state, bean).id, default: 0] += dayPower(used: used, add: add)
                used += add
            }
        }
        return power
    }

    /// 那天已經累計 used 分鐘，這顆再加 add 分鐘，拿到多少神力。
    /// 前 dailyFullMinutes 全額、到 dailyCapMinutes 為止減半、之後不給；一顆跨過界線就切開算。
    static func dayPower(used: Double, add: Double) -> Double {
        let full = TribeRule.dailyFullMinutes
        let cap = TribeRule.dailyCapMinutes
        let end = used + add
        let whole = max(0, min(end, full) - min(used, full))
        let half = max(0, min(end, cap) - max(used, full))
        return whole + half * TribeRule.overRate
    }
}
