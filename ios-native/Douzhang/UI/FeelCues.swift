import Foundation

/// 鈴響時拖著放開的那顆：放手那一刻在螢幕上的框、往下多快、上面是什麼、什麼時候放的。
struct Toss {
    var frame: CGRect
    var speed: Double
    var token: BellToken
    /// 開機到放手的秒數（ProcessInfo.systemUptime）
    var heldAt: TimeInterval
}

/// 手感層（12-20）跨畫面傳的兩樣東西，只活在記憶體裡。是盒子不是狀態：改了不該讓任何畫面重算。
/// 鈴響時收下那一刻整頁就換掉了，放手的那顆要交給下一個畫面接著掉；
/// 作廢那一刻計時中的大時間也已經不在，收起來的色塊要知道從哪出發。
@MainActor
final class FeelCues {
    static let shared = FeelCues()

    /// 計時中大時間在螢幕上的那一格；還沒量到是 zero
    var ring = CGRect.zero
    /// 鈴響時 +N 原位在螢幕上的框：按鈕收下的從這裡掉（BellTokenSlot 量的）；還沒量到是 zero
    var token = CGRect.zero
    private var toss: Toss?

    private init() {}

    func hold(_ toss: Toss) {
        self.toss = toss
    }

    /// 看一眼放手的那顆，不拿走：收下祭拜要知道從哪裡掉、多快（HomeRunPage.keep）
    func peek(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Toss? {
        guard let toss, now - toss.heldAt <= Tokens.Heft.tossFresh else { return nil }
        return toss
    }

    /// 拿走放手的那顆：只給一次；放太久的（中間隔了休息、切走）不給。
    func take(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Toss? {
        defer { toss = nil }
        return peek(now: now)
    }
}
