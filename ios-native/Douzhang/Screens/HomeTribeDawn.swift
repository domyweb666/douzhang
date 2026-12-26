import SwiftUI

private struct FolkCheersKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 場景裡的村民舉著手（鈴響時）。用環境值傳進 PixelField，中間的 TribeYard 不用跟著多一欄
    var folkCheers: Bool {
        get { self[FolkCheersKey.self] }
        set { self[FolkCheersKey.self] = newValue }
    }
}

/// 計時中與鈴響時場景的太陽與天色怎麼算。畫面在 HomeTribeScene（四態同一個）。
/// 太陽沿弧線走：一分鐘一格，停在走到的那一格（PixelSunArc，畫在場景裡）；天色從清晨色變成平常的天空色。
/// 天色量化成 dawnSteps 階。延長（endAt 變了）自然跟著算。不補間，所以減少動態時也是同一個畫法。
/// 鈴響停在終點、天色是走完的樣子；手機時鐘被往回調也停在終點。
struct HomeTribeDawn {
    private let run: FocusRun
    private let now: Millis

    /// 讀一次現在幾點：每 dawnBeat 秒重建一次（HomeTribeScene 的 TimelineView）
    init(run: FocusRun, isRinging: Bool) {
        let clock = TimeText.nowMillis()
        self.run = run
        now = isRinging ? max(clock, run.endAt) : clock
    }

    /// 天色亮到幾成
    var share: Double {
        HomeTribeDawn.stepped(Grow.progress(.focus(run), now: now))
    }

    /// 太陽走的弧線。top 是最高那一點在哪（場景的座標）
    func arc(top: CGFloat) -> PixelSunArc {
        PixelSunArc(run: run, now: now, top: top)
    }

    /// 出門時畫幾個人影。村民不出門之後畫面沒有在用，留給還沒刪的地圖檔與它的測試。
    static func walkers(_ people: Int) -> Int {
        min(Tokens.TribeArt.trekMost, max(1, people - 1))
    }

    /// 進度量化成 dawnSteps 階（往下取）：0 還是 0、1 還是 1。
    static func stepped(_ progress: Double) -> Double {
        let steps = Tokens.TribePage.dawnSteps
        let safe = progress.isFinite ? min(max(progress, 0), 1) : 1
        return (safe * steps).rounded(.down) / steps
    }
}
