import Foundation

/// 鈴響時拖著放開的那顆：放手那一刻在螢幕上的框、往下多快、上面是什麼、什麼時候放的。
struct Toss {
    var frame: CGRect
    var speed: Double
    var token: BellToken
    /// 開機到放手的秒數（ProcessInfo.systemUptime）
    var heldAt: TimeInterval
}

/// 鈴響那一頁每一塊在螢幕上的框：收下之後照原位疊一份淡掉（HomeBellGhost）。沒量到的是 zero。
struct BellFrames: Equatable {
    var plates = CGRect.zero
    var title = CGRect.zero
    var lines = CGRect.zero
    var today = CGRect.zero
    /// 「今天」那條這時候有沒有第二行（寫給自己的那句）；太高時只留一行
    var showsNote = false
    var deck = CGRect.zero
}

/// 手感層（12-20）跨畫面傳的幾樣東西，只活在記憶體裡。是盒子不是狀態：改了不該讓任何畫面重算。
/// 鈴響時收下那一刻整頁就換掉了，那一顆從哪裡掉、多快要交給收下祭拜（TribeDesk.beginKneel）；
/// 作廢那一刻計時中的大時間也已經不在，收起來的色塊要知道從哪出發。
@MainActor
final class FeelCues {
    static let shared = FeelCues()

    /// 計時中大時間在螢幕上的那一格；還沒量到是 zero
    var ring = CGRect.zero
    /// 鈴響時 +N 原位在螢幕上的框：按鈕收下的從這裡掉（BellTokenSlot 量的）；還沒量到是 zero
    var token = CGRect.zero
    /// 那一顆長什麼樣子：按鈕收下的照它畫著往下掉
    var face: BellToken?
    /// 鈴響那一頁其他幾塊的框（BellMark 量的）
    var bell = BellFrames()
    private var toss: Toss?

    private init() {}

    func hold(_ toss: Toss) {
        self.toss = toss
    }

    /// 拿走放手的那顆（HomeRunPage.keep 收下的同一下）：只給一次；放太久的不給。
    func take(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Toss? {
        defer { toss = nil }
        guard let toss, now - toss.heldAt <= Tokens.Heft.tossFresh else { return nil }
        return toss
    }
}
