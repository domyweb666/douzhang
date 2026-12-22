import SwiftUI

/// 計時中主畫面後面的部落：跟待機是同一個場景，地面矮一點（讓出環與時間的位置）。
/// 太陽照進度從地平線下面升上來，天色從清晨色變成平常的天空色。不能點、不開半頁、讀屏略過。
/// 進度跟中間那一圈（FocusRing）同一個算法；每 dawnBeat 秒算一次、量化成 dawnSteps 階，
/// 階數沒變場景就不重畫。延長（endAt 變了）自然跟著算。部落關掉就不畫。
/// 按下開始的那一刻村民走出畫面，之後遠遠的人影跟著同一個進度從左走到右。
/// 往外撐掉頁面的內距與安全區（HomeTribeBack 的做法）；frame 是計時中那一頁內容的框。
struct HomeTribeDawn: View {
    var run: FocusRun
    var frame: Anchor<CGRect>?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    @Environment(\.displayScale) private var displayScale

    private var away: Bool {
        guard let pager else { return model.page != .home }
        return pager.rest != .home
    }

    var body: some View {
        if let book, book.isOn, let frame {
            GeometryReader { proxy in
                let base = HomeTribeDawn.horizon(proxy[frame])
                let horizonY = base + TripShelfRoom.drop(
                    ground: proxy.size.height - base,
                    width: proxy.size.width,
                    displayScale: displayScale,
                    items: desk?.trip.shelf ?? []
                )
                TimelineView(.periodic(from: .now, by: Tokens.TribePage.dawnBeat)) { _ in
                    let dawn = HomeTribeDawn.stepped(
                        Grow.progress(.focus(run), now: TimeText.nowMillis())
                    )
                    TribeYard(
                        horizonY: horizonY,
                        paused: away,
                        dawn: dawn,
                        locked: true,
                        trek: trek(dawn),
                        leavingAt: Store.date(run.startedAt)
                    )
                }
            }
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .vertical)
            .accessibilityHidden(true)
        }
    }

    /// 這一顆村民有出門才有人影：記了去哪，或是沒有新的路、去熟的地方走走。
    /// 計時到一半才打開部落的那顆沒有出門，村民留在家。
    private func trek(_ progress: Double) -> PixelTrek? {
        guard let shot = desk?.trips, let trips else { return nil }
        guard trips.sheet.orders[run.id] != nil || shot.next == nil else { return nil }
        return PixelTrek(count: HomeTribeDawn.walkers(shot.people), progress: progress)
    }

    /// 留一個人顧火，其他都出門；最多畫 trekMost 個，最少一個。
    static func walkers(_ people: Int) -> Int {
        min(Tokens.TribeArt.trekMost, max(1, people - 1))
    }

    /// 地平線放多高：內容的框最下面留 dawnShare（最少 pileMin）給地面。比待機那頁矮：
    /// 環下面那行時間要落在天空上，壓在房子上會看不清楚（12-22 第一輪截圖）。再往下 skyGap。
    static func horizon(_ box: CGRect) -> CGFloat {
        let room = max(Tokens.Home.pileMin, box.height * Tokens.TribePage.dawnShare)
        return box.maxY - room + Tokens.TribePage.skyGap
    }

    /// 進度量化成 dawnSteps 階（往下取）：0 還是 0、1 還是 1。
    static func stepped(_ progress: Double) -> Double {
        let steps = Tokens.TribePage.dawnSteps
        let safe = progress.isFinite ? min(max(progress, 0), 1) : 1
        return (safe * steps).rounded(.down) / steps
    }
}
