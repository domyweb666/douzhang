import SwiftUI

/// 整頁部落：待機左上的「部落」、地圖上家那一格、休息畫面打開的。
/// 場景是 TribeYard；上面一排時代名、「日記」與「關閉」，再一排物資，最下面一顆「用物資」。
/// 那顆鈕有自己的一條，不疊在場景上：營火、村民與客人都在場景最下面那一排。
/// 共用同一份 TribeDesk：在這裡蓋的，關掉回去首頁就是那個樣子。
/// 休息到點回到待機，這一頁留著（正蓋到一半不把人趕走）；開始計時、響了才自己收（HomeTribe）。
struct TribeScreen: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var diary = false

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Colors.background.ignoresSafeArea()
            VStack(spacing: .zero) {
                GeometryReader { proxy in
                    TribeYard(
                        horizonY: TribeScreen.horizon(proxy.size, displayScale: displayScale),
                        paused: false
                    )
                }
                .ignoresSafeArea(edges: [.top, .horizontal])
                spend
            }
            header
        }
        // 有話要問的村民、用物資
        .background { TripPanelHost(desk: desk) }
        .overlay(alignment: .top) {
            TribeToastLine(toast: desk.toast)
                .padding(.horizontal, Tokens.Layout.screenMargin)
        }
        .task { await openCamp() }
        .task { await openForShot() }
    }

    private var spend: some View {
        BigButton(label: WordsSpend.title) { openSpend(nil) }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.vertical, Tokens.Layout.group)
            // 字再放大，鈕的高度放不下
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func openSpend(_ spot: LandSpot?) {
        guard desk.snapshot?.hasFire == true else {
            desk.say(WordsTribeUI.needFire)
            return
        }
        desk.trip.panel = .spend(spot)
    }

    /// 從地圖點了據點進來的：這一頁升好了才開半頁，還在升的時候開會被系統丟掉。
    private func openCamp() async {
        guard let spot = desk.trip.takeCamp() else { return }
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
        if !Task.isCancelled {
            openSpend(spot)
        }
    }

    /// 日記的半頁掛在自己這顆鈕上（精怪的說明掛在 header、地塊的掛在 TribeYard），才不會互相擋。
    private var diaryPill: some View {
        SoftPill(label: WordsTribeUI.diary, a11yLabel: WordsTribeUI.diary) { diary = true }
            .sheet(isPresented: $diary) { diarySheet }
    }

    @ViewBuilder private var diarySheet: some View {
        if let book, let shot = desk.snapshot {
            NavigationStack {
                TribeDiary(snapshot: shot, book: book)
            }
            .environment(desk)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(Tokens.Shape.radiusSheet)
        }
    }

    /// 開發版截圖走查：這一頁開好了再開裡面的，跟用手點同一條路。
    private func openForShot() async {
        guard LaunchOptions.tribeShot else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 4))
        if LaunchOptions.tribeDiary {
            diary = true
        }
        if let plot = LaunchOptions.tribePlot {
            desk.tap(plot)
        }
        if LaunchOptions.tribeWorship {
            desk.pose()
        }
        if LaunchOptions.tribeRejoice {
            desk.poseSky()
        }
        if LaunchOptions.tribeSpend {
            openSpend(nil)
        }
    }

    /// 只佔最上面那一塊；下面的地照樣點得到。
    private var header: some View {
        VStack(spacing: Tokens.Layout.group) {
            HStack(spacing: Tokens.Layout.group) {
                if let era = desk.snapshot?.era {
                    Text(WordsTribe.eraName(era))
                        .font(Tokens.Fonts.title3)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: .zero)
                diaryPill
                SoftPill(label: Words.close, a11yLabel: Words.close) { dismiss() }
            }
            if let shot = desk.snapshot {
                TribeStockRow(stocks: shot.stocks, bump: desk.bump)
            }
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
        .padding(.top, Tokens.Space.m)
        // 字再放大，物資列會蓋到地上
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // 在這一頁點到精怪：說明半頁由這一頁開（地塊的半頁在 TribeYard，不掛在同一個 View 上）
        .modifier(TribeMeetSheet(desk: desk))
    }

    /// 地平線放多高：地面照原本的高度貼著底；畫面太矮放不下，天空至少留整頁的 coverSky。
    static func horizon(_ size: CGSize, displayScale: CGFloat) -> CGFloat {
        let ground = PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale)
        return max(size.height - ground, size.height * Tokens.TribePage.coverSky)
    }
}
