import Foundation

/// 換物資一次換幾份：都是「拿幾份」，lot（10）的倍數。
/// 換幾份都只記一筆 TreeSwap（gave、got 本來就寫得下，舊版也讀得懂），不拆成好幾筆 10 份：
/// 最多只記 swapsMax 筆，拆開的話換一次大的就用掉好幾十筆。
enum TreeSwapLot {
    /// 手上有 balance 份，最多拿得到幾份；連最少的一次都不夠是 0
    static func most(balance: Int, rate: Int) -> Int {
        let lot = TreeRule.swapLot
        guard rate > 0, balance > 0 else { return 0 }
        return min(balance / rate, TreeRule.swapGot.upperBound) / lot * lot
    }

    /// 加減之後要停在幾份：最少一次、最多換到夠換為止，一定是 lot 的倍數。連最少的都不夠時停在最少
    static func fitted(_ got: Int, most: Int) -> Int {
        let lot = TreeRule.swapLot
        return max(lot, min(got, most) / lot * lot)
    }
}
