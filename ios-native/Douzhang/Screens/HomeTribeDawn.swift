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

/// 計時中與鈴響時主畫面後面的部落（HomeRunPage 同一個，響的那一刻不重建）：跟待機、整頁部落是同一個場景，地平線也跟待機同一個算法（HomeSkyline）。
/// 太陽沿弧線走：一分鐘一格，停在走到的那一格（PixelSunArc，畫在場景裡）；天色從清晨色變成平常的天空色。
/// 不能點、不開半頁、讀屏略過。每 dawnBeat 秒算一次，從這一趟開始那一刻數起，整分鐘那一拍剛好會算到；
/// 天色量化成 dawnSteps 階。延長（endAt 變了）自然跟著算。不補間，所以減少動態時也是同一個畫法。
/// 鈴響（ringing）：太陽停在終點、天色是走完的樣子，村民舉手、照常走動，位置才接得上。
/// 部落關掉就只鋪紙。村民留在家（12-24 起不出門了），所以不給人影、不給出發的時刻。
/// 往外撐掉頁面的內距、上到狀態列後面，下到土層的上緣；frame 是天空那一塊的框。
struct HomeTribeDawn: View {
    var run: FocusRun
    var frame: Anchor<CGRect>?
    var ringing = false
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    @Environment(\.displayScale) private var displayScale

    private var away: Bool {
        guard let pager else { return model.page != .home }
        return pager.rest != .home
    }

    var body: some View {
        if let book, book.isOn {
            if let frame {
                GeometryReader { proxy in
                    scene(sky: proxy[frame], size: proxy.size)
                }
                .padding(.horizontal, -Tokens.Layout.screenMargin)
                .ignoresSafeArea(edges: .top)
                .accessibilityHidden(true)
            }
        } else {
            HomePlainBack()
        }
    }

    private func scene(sky: CGRect, size: CGSize) -> some View {
        let horizonY = HomeSkyline.horizon(
            sky: sky,
            size: size,
            displayScale: displayScale,
            era: desk?.snapshot?.era ?? .stone
        )
        let start = Date(timeIntervalSince1970: run.startedAt / Params.msPerSecond)
        return TimelineView(.periodic(from: start, by: Tokens.TribePage.dawnBeat)) { _ in
            // 手機時鐘被往回調也停在終點
            let clock = TimeText.nowMillis()
            let now = ringing ? max(clock, run.endAt) : clock
            TribeYard(
                horizonY: horizonY,
                paused: away,
                dawn: HomeTribeDawn.stepped(Grow.progress(.focus(run), now: now)),
                locked: true,
                arc: PixelSunArc(run: run, now: now, top: sky.minY + Tokens.PixelHome.arcDrop)
            )
            .environment(\.folkCheers, ringing)
        }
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
