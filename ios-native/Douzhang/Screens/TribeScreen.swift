import SwiftUI

/// 整頁部落：休息畫面那張卡打開的（休息那頁沒有地）；從休息開樹選了要蓋的，也在這裡選地。
/// 場景是 TribeYard；上面一排時代名、「科技樹」「日記」與「關閉」，再一排物資，學會以物易物多一顆「換物資」。
/// 共用同一份 TribeDesk：在這裡蓋的，關掉回去首頁就是那個樣子。
/// 休息到點回到待機，這一頁留著（正蓋到一半不把人趕走）；開始計時、響了才自己收（HomeTribe）。
/// 日記掛在日記鈕、換物資掛在它那顆鈕、精怪的說明掛在 header、地塊的半頁在 TribeYard、
/// 樹頁掛在後面一塊看不見的底上，各在不同的 View 上才不會互相擋。
struct TribeScreen: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var diary = false
    @State private var swapping = false

    var body: some View {
        ZStack(alignment: .top) {
            // 場景下面那一條（Home 指示條後面）跟首頁一樣是土色
            Tokens.Pixel.soil.ignoresSafeArea()
            GeometryReader { proxy in
                TribeYard(
                    horizonY: TribeScreen.horizon(proxy.size, displayScale: displayScale),
                    paused: desk.tree.isOpen
                )
            }
            .ignoresSafeArea(edges: [.top, .horizontal])
            header
        }
        .background { treeHost }
        .task { await openForShot() }
    }

    /// 這一頁自己開的樹頁（首頁那一個在整頁部落開著時不開）。選了要蓋的，樹頁收掉就在這一頁選地。
    private var treeHost: some View {
        @Bindable var tree = desk.tree
        return Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .fullScreenCover(isPresented: $tree.isOpen) {
                TreeScreen().environment(desk)
            }
    }

    private var treePill: some View {
        SoftPill(
            label: WordsTree.pill(ready: desk.snapshot?.tree.ready ?? 0),
            a11yLabel: WordsTree.pillSpoken(ready: desk.snapshot?.tree.ready ?? 0)
        ) {
            desk.tree.open(at: nil)
        }
    }

    /// 日記的半頁掛在自己這顆鈕上，才不會跟別的半頁互相擋。
    private var diaryPill: some View {
        SoftPill(label: WordsTribeUI.diary, a11yLabel: WordsTribeUI.diary) { diary = true }
            .sheet(isPresented: $diary) { diarySheet }
    }

    @ViewBuilder private var diarySheet: some View {
        if let book, let shot = desk.snapshot {
            NavigationStack {
                TribeDiary(snapshot: shot, book: book)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .pixelSheetShell()
        }
    }

    /// 學會以物易物才有。半頁掛在自己這顆鈕上。
    @ViewBuilder private var swapPill: some View {
        if desk.snapshot?.tree.swapRate != nil {
            PixelSheetSwapButton { swapping = true }
                .sheet(isPresented: $swapping) {
                    TreeSwapSheet().environment(desk)
                }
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
        if LaunchOptions.tribeSwap {
            swapping = true
        }
    }

    /// 只佔最上面那一塊；下面的地照樣點得到。選地模式那一條與那句話接在物資列下面。
    private var header: some View {
        VStack(spacing: Tokens.Layout.group) {
            HStack(spacing: Tokens.Layout.item) {
                if let era = desk.snapshot?.era {
                    Text(WordsTribe.eraName(era))
                        .font(Tokens.Fonts.title3)
                        .foregroundStyle(Tokens.Pixel.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(Tokens.Home.shrink)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: .zero)
                treePill
                diaryPill
                SoftPill(label: Words.close, a11yLabel: Words.close) { dismiss() }
            }
            if let shot = desk.snapshot {
                // 介面改版 DD3：「換」那顆放在物資條右邊（原本自己一排）
                HStack(alignment: .top, spacing: Tokens.Layout.item) {
                    TribeStockRow(stocks: shot.stocks, bump: desk.bump)
                    swapPill
                }
            }
            if !desk.tree.isOpen, let line = desk.placingLine {
                TribePlantBar(text: line) { desk.stopPlacing() }
            }
            TribeToastLine(toast: desk.toast)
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
