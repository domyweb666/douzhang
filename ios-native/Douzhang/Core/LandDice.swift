import Foundation

/// 產生地圖用的骰子。只用 UInt32 整數，跟原型 logic.js 的 dice32 一字不差：
/// 同一個種子在每台機器都要擲出一樣的數，所以不准換成系統的亂數。
struct LandDice {
    private var state: UInt32

    init(seed: UInt32) {
        state = seed
    }

    mutating func next() -> UInt32 {
        state &+= 0x6D2B_79F5
        let first = (state ^ (state >> 15)) &* (state | 1)
        let second = (first ^ (first >> 7)) &* (first | 61)
        let mixed = first ^ (first &+ second)
        return mixed ^ (mixed >> 14)
    }

    /// 0 到 count - 1。count 要大於 0
    mutating func roll(_ count: Int) -> Int {
        Int(next()) % count
    }
}
