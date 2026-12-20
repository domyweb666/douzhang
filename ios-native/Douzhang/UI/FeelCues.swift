import Foundation

/// 鈴響頁拖著放開的那顆：放手那一刻在螢幕上的哪裡、多大、往下多快、什麼色、什麼時候放的。
struct Toss {
    var x: Double
    var y: Double
    var size: Double
    var speed: Double
    var tint: TagTint
    /// 開機到放手的秒數（ProcessInfo.systemUptime）
    var heldAt: TimeInterval
}

/// 手感層（12-20）跨畫面傳的兩樣東西，只活在記憶體裡。是盒子不是狀態：改了不該讓任何畫面重算。
/// 鈴響頁收下那一刻整頁就換掉了，放手的那顆要交給下一個畫面接著掉；
/// 作廢那一刻計時中的番茄也已經不在，種子要知道它原本在哪。
@MainActor
final class FeelCues {
    static let shared = FeelCues()

    /// 計時中那顆番茄在螢幕上的框（全熟大小那一格）；還沒量到是 zero
    var ring = CGRect.zero
    private var toss: Toss?

    private init() {}

    func hold(_ toss: Toss) {
        self.toss = toss
    }

    /// 拿走放手的那顆：只給一次；放太久的（中間隔了休息、切走）不給，番茄堆照常掛藤掉。
    func take(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Toss? {
        let held = toss
        toss = nil
        guard let held, now - held.heldAt <= Tokens.Heft.tossFresh else { return nil }
        return held
    }
}
