import SwiftUI

/// 開始鈕那一塊（背景音・開始・標籤那排加出門膠囊）的框，從待機那頁往後送給背景的部落：
/// 地平線就在這一塊的下緣再往下一點（JarStartKey 的寫法）。
struct TribeSkylineKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// 首頁上跟部落有關的那一層：右上角的時代鈕（點了開日記半頁）、最上面那句話、休息時開的整頁部落，
/// 還有什麼時候重算（紀錄、標籤、地塊、開關變了）。部落的場景本身在待機那頁的背景（HomeTribeBack）。
/// 設定裡把部落關掉，這一層什麼都不畫。開始計時、響了：半頁、日記、整頁全部收掉。
/// 地塊的半頁掛在 TribeYard、日記掛在時代鈕、整頁掛在這裡、精怪的說明掛在後面一塊看不見的底上，
/// 各在不同的 View 上才不會互相擋。計時中後面的場景在 HomeTribeDawn（HomeScreen 掛的），
/// 所以紀錄變了照樣重算（refresh 不看現在是哪一態）；時代鈕與那句話計時中照舊不顯示。
struct HomeTribe: ViewModifier {
    var desk: TribeDesk
    /// 整頁部落開著（休息畫面那張卡打開的，所以開關由 HomeScreen 拿著）
    @Binding var cover: Bool
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @State private var diary = false

    /// 只有待機與休息看得到部落
    private var canShow: Bool {
        guard let book, book.isOn else { return false }
        return model.phase == .idle || model.phase == .rest
    }

    func body(content: Content) -> some View {
        content
            .environment(desk)
            .overlay(alignment: .topTrailing) { chip }
            // 休息畫面的卡片自己會講這顆換到什麼；整頁部落有自己的那一條
            .overlay(alignment: .top) {
                TribeToastLine(toast: model.phase == .idle && !cover ? desk.toast : nil)
            }
            .background { spiritHost }
            // 出門、提問、擺出來的東西那三種半頁，與出門紀錄變了的重算
            .modifier(HomeTrip(desk: desk, covered: cover))
            .fullScreenCover(isPresented: $cover) {
                TribeScreen().environment(desk)
            }
            // 整頁部落開或關：說明半頁跟著收，不會關掉整頁之後在首頁再跳出來一次
            .onChange(of: cover) { _, _ in desk.met = nil }
            .onChange(of: model.state.days, initial: true) { _, _ in refresh() }
            .onChange(of: model.state.settings.types) { _, _ in refresh() }
            .onChange(of: book?.plots) { _, _ in refresh() }
            .onChange(of: book?.isOn) { _, _ in refresh() }
            .onChange(of: canShow) { _, can in
                if !can {
                    closeAll()
                }
            }
            .task { await openForShot() }
    }

    /// 時代鈕與它開的日記半頁。日記自己帶標題與關閉鈕。
    private var chip: some View {
        ZStack {
            if canShow, let era = desk.snapshot?.era {
                TribeEraChip(era: era) { diary = true }
                    .padding(.top, Tokens.Space.m)
            }
        }
        .sheet(isPresented: $diary) { diarySheet }
    }

    /// 點精怪開的說明半頁掛在這裡。整頁部落開著時由整頁自己開（TribeScreen）。
    private var spiritHost: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .modifier(TribeMeetSheet(desk: desk, presents: !cover))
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

    /// 重算一次；待機時順便看剛收下的那顆要不要講（響了很久才收，收下直接回待機）。
    private func refresh() {
        guard let book, book.isOn else {
            desk.closeAll()
            return
        }
        let now = TimeText.nowMillis()
        desk.refresh(model.state, book: book, trips: trips, now: now)
        if model.phase == .idle {
            desk.greet(now: now)
        }
    }

    private func closeAll() {
        diary = false
        cover = false
        desk.closeAll()
    }

    /// 開發版截圖走查：排版好了再開，跟用手點同一條路。
    private func openForShot() async {
        let isBook = LaunchOptions.tripShot == .book
        guard LaunchOptions.tribeShot || isBook else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        guard canShow else { return }
        if LaunchOptions.tribeDiary || isBook {
            diary = true
        }
        if LaunchOptions.tribeCover, model.phase == .rest {
            cover = true
        }
        if let plot = LaunchOptions.tribePlot {
            desk.tap(plot)
        }
        if LaunchOptions.tribeWorship {
            desk.pose()
        }
    }
}

/// 右上角的時代膠囊：時代名＋一本書，點了看日記。待機與休息才有。
/// 看起來是小膠囊，點得到的範圍撐到最小點擊高度。
struct TribeEraChip: View {
    var era: TribeEra
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.tight) {
                Text(WordsTribe.eraName(era)).lineLimit(1)
                Image(systemName: "book")
            }
            .font(Tokens.Fonts.chipSmall)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .padding(.horizontal, Tokens.Layout.group)
            .padding(.vertical, Tokens.Layout.tight)
            .background(Tokens.Colors.card, in: Capsule())
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        // 字再放大，會壓到左邊的標籤膠囊
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityLabel(WordsTribeUI.eraChipSpoken(era))
    }
}

/// 待機那頁後面的整頁部落：往外撐掉頁面的內距與安全區，上到狀態列後面、下到螢幕底。
/// 地平線從開始鈕那一塊的下緣算（skyline 換成這一層自己的座標）。部落關掉就不畫。
/// 擺了東西時地平線再往下讓一點，不壓到出門膠囊（TripShelfRoom）。
/// 左右滑到一半就先停掉走動（PagerMotion.rest 是空的），停回主畫面再走，滑的時候才不搶畫格。
struct HomeTribeBack: View {
    var skyline: Anchor<CGRect>?
    /// 整頁部落蓋在上面：這一個停著，也不開半頁
    var covered: Bool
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
        if let book, book.isOn, let skyline {
            GeometryReader { proxy in
                let horizonY = proxy[skyline].maxY + Tokens.TribePage.skyGap
                TribeYard(
                    horizonY: horizonY + TripShelfRoom.drop(
                        ground: proxy.size.height - horizonY,
                        width: proxy.size.width,
                        displayScale: displayScale,
                        items: desk?.trip.shelf ?? []
                    ),
                    paused: away || covered,
                    presents: !covered
                )
            }
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .vertical)
        }
    }
}
