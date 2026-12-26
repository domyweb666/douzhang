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

/// 待機那一頁每一塊在螢幕上的框：按開始之後照原位疊一份淡掉（HomeIdleGhost）。沒量到的是 zero。
struct IdleFrames: Equatable {
    var plates = CGRect.zero
    var lines = CGRect.zero
    var arrows = CGRect.zero
    var deck = CGRect.zero
    /// 太陽與雲的腳在哪（場景自己的座標）；還沒量到是 nil
    var sunFoot: CGFloat?
    /// 場景的地面多高：按開始之後換了頁，地平線照這個不動；還沒量到是 nil
    var floor: TribeFloor?
}

/// 按開始前待機那一頁寫的東西。開始之後改過的長度、作廢那句就清掉了，所以在按下的那一刻拿。
struct HomeIdleFaces {
    var type: TagType
    var len: Double
    /// 剛作廢那句事實；沒有是 nil
    var line: String?
    var era: TribeEra?
    /// 科技樹牌子上的數字
    var ready: Int
    var frames: IdleFrames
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
    /// 待機那一頁幾塊的框（IdleMark 量的）
    var idle = IdleFrames()
    /// 在待機那一頁按了開始、狀態還沒換好（第一次會先問通知權限）；減少動態、部落關掉不放
    private var press: HomeIdleFaces?
    private var toss: Toss?

    private init() {}

    /// 按開始的那一下放好。不是在這一頁按的（鎖定畫面、小工具）沒有人放，就不演
    func hold(_ press: HomeIdleFaces?) {
        self.press = press
    }

    /// 拿走按開始的那一下（HomeTribe 看到開始計時了）：只給一次
    func takePress() -> HomeIdleFaces? {
        defer { press = nil }
        return press
    }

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
