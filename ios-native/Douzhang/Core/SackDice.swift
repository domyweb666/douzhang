import Foundation

/// 一趟的骰子：只從那一趟的編號算，每台、每次開 app 都一樣。
/// 不准換成 Hasher、hashValue、系統亂數：那些每次開 app 都不同。答案跟 sim_sack.py 的 roll_of 對過。
enum SackDice {
    private static let basis: UInt32 = 2_166_136_261
    private static let prime: UInt32 = 16_777_619
    private static let step: UInt32 = 0x6D2B_79F5

    /// 0...9999。key 是 Tribe.key(of:)（那一趟的編號，從開始時刻來，例如 "r1798300800000"）
    static func roll(_ key: String) -> Int {
        var hash = basis
        // 分開走，不先接成一條新的字串：一萬趟就是一萬條
        for part in [SackRule.salt.utf8, key.utf8] {
            for byte in part {
                hash = (hash ^ UInt32(byte)) &* prime
            }
        }
        return Int(mixed(hash) % UInt32(SackRule.dice))
    }

    /// 相近的編號攪開：連著幾毫秒、每半小時一趟的編號只差一兩個字。
    private static func mixed(_ seed: UInt32) -> UInt32 {
        let state = seed &+ step
        let first = (state ^ (state >> 15)) &* (state | 1)
        let second = (first ^ (first >> 7)) &* (first | 61)
        let both = first ^ (first &+ second)
        return both ^ (both >> 14)
    }
}
