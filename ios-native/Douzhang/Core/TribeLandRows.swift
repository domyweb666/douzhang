import Foundation

/// 畫面上排幾排地。
extension TribeLand {
    /// 畫面真的要排幾排：照時代（TribeRule.shownRows），但有東西的地塊一定要排得到。
    /// 別台同步來的擺法先到、番茄後到時，時代還沒跟上，那幾排也要看得到。
    /// tree 是樹開出來的地有幾排（GroveShot.landRows），也要看得到。跟時代分開傳：
    /// 換時代的動畫拿現在的地塊配舊時代算「換前幾排」，只看地塊開了沒會前後一樣高。
    static func shownRows(era: TribeEra, plots: [TribePlotState], tree: Int = 0) -> Int {
        let last = plots.indices.last { isUsed(plots[$0]) }
        let used = last.map { $0 / TribeRule.gridColumns + 1 } ?? 0
        let rows = max(TribeRule.shownRows(era), used, tree)
        return min(TribeRule.gridRows, max(TribeRule.shownRowsMin, rows))
    }

    /// 地上有東西（在蓋或蓋好）。
    private static func isUsed(_ state: TribePlotState) -> Bool {
        switch state {
        case .site, .done: true
        case .locked, .empty: false
        }
    }
}
