import Foundation

/// 房子（與以前學的技術）多給的物資。跟 Tribe.hauls 同一種寫法：全部從紀錄與地塊重新算，
/// 不存任何「今天領過了」的狀態，所以刪掉、匯入、同步之後自然是對的。
struct TreeBonus: Equatable {
    /// 標籤 → 份數
    var byType: [String: Int] = [:]
    /// 番茄編號（Tribe.key(of:)）→ 份數
    var byBean: [String: Int] = [:]
}

extension Tribe {
    /// 每一趟多拿幾份，算法在 Grove.bonuses：滿 bonusMinutes 分鐘、自己換到的份數大於 0，
    /// 收下時刻不早於蓋好（學會）那一刻。
    static func bonus(
        _ state: AppState,
        plots: [Int: TribePlot] = [:],
        tree: TreeLog
    ) -> TreeBonus {
        let trips = Grove.trips(state, sacks: SackHauls())
        let more = Grove.bonuses(trips, land: GroveLand(plots: plots, tree: tree), tree: tree)
        return zip(trips, more).reduce(into: TreeBonus()) { found, pair in
            guard pair.1 > 0 else { return }
            found.byBean[pair.0.key, default: 0] += pair.1
            found.byType[pair.0.typeId, default: 0] += pair.1
        }
    }
}
