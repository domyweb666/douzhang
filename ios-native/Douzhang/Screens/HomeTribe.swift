import SwiftUI

/// 一塊的框往後送給背景：待機是底板（地圖看得到的地方到它上緣），計時中是那一頁的內容（算地平線）。
struct TribeSkylineKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// 首頁上跟部落有關的那一層：角落的「部落」（點了開整頁部落，日記從那裡進）、最上面那句話，
/// 還有什麼時候重算（紀錄、標籤、地塊、開關變了）。待機的膠囊在左上，休息時左上是標籤、改放右上。
/// 待機時有村民等著問事情，下面多一顆「有人找你」。
/// 設定裡把部落關掉，這一層什麼都不畫。開始計時、響了：半頁、整頁全部收掉。
/// 地塊的半頁掛在 TribeYard、日記掛在整頁部落、整頁掛在這裡、精怪的說明掛在後面一塊看不見的底上，
/// 各在不同的 View 上才不會互相擋。計時中後面的場景在 HomeTribeDawn（HomeScreen 掛的），
/// 所以紀錄變了照樣重算（refresh 不看現在是哪一態）；膠囊與那句話計時中不顯示。
struct HomeTribe: ViewModifier {
    var desk: TribeDesk
    /// 整頁部落開著（地圖上的家、休息畫面也會打開，所以開關由 HomeScreen 拿著）
    @Binding var cover: Bool
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?

    /// 只有待機與休息進得去部落
    private var canShow: Bool {
        guard let book, book.isOn else { return false }
        return model.phase == .idle || model.phase == .rest
    }

    func body(content: Content) -> some View {
        content
            .environment(desk)
            .overlay(alignment: model.phase == .idle ? .topLeading : .topTrailing) { chip }
            // 休息畫面的卡片自己會講這顆換到什麼；整頁部落有自己的那一條
            .overlay(alignment: .top) {
                TribeToastLine(toast: model.phase == .idle && !cover ? desk.toast : nil)
                    .padding(.top, Tokens.LandPage.toastDrop)
            }
            .background { spiritHost }
            // 東西、提問、整張地圖，與出門紀錄變了的重算
            .modifier(HomeTrip(desk: desk, covered: cover) { cover = true })
            .fullScreenCover(isPresented: $cover) {
                TribeScreen().environment(desk)
            }
            // 整頁部落開或關：說明半頁跟著收，不會關掉整頁之後在首頁再跳出來一次
            .onChange(of: cover) { _, _ in desk.met = nil }
            .onChange(of: model.state.days, initial: true) { _, _ in refresh() }
            .onChange(of: model.state.settings.types) { _, _ in refresh() }
            .onChange(of: book?.plots) { _, _ in refreshPlots() }
            .onChange(of: book?.isOn) { _, _ in refresh() }
            .onChange(of: canShow) { _, can in
                if !can {
                    closeAll()
                }
            }
            .task { await openForShot() }
    }

    @ViewBuilder private var chip: some View {
        if canShow {
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                LandPill(label: WordsTribeUI.title) { cover = true }
                asking
            }
            .padding(.top, Tokens.Space.m)
        }
    }

    /// 有村民等著問事情。一直跳過休息的人看不到提問卡，從這裡也回答得到。
    /// 只有字：不閃、不震、沒有紅點。休息時由卡片自己問，這裡不出現。
    @ViewBuilder private var asking: some View {
        if model.phase == .idle, let ask = desk.trips?.ask {
            LandPill(label: WordsTrip.someone) { desk.trip.panel = .ask(ask) }
                .accessibilityHint(WordsTrip.someoneHint)
        }
    }

    /// 點精怪開的說明半頁掛在這裡。整頁部落開著時由整頁自己開（TribeScreen）。
    private var spiritHost: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .modifier(TribeMeetSheet(desk: desk, presents: !cover))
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

    /// 在部落裡蓋東西的當下已經算過一次，不再算第二次。
    private func refreshPlots() {
        if let book, let trips, desk.isCurrent(plots: book.plots, sheet: trips.sheet) {
            return
        }
        refresh()
    }

    private func closeAll() {
        cover = false
        desk.closeAll()
    }

    /// 開發版截圖走查：排版好了再開，跟用手點同一條路。日記、點地、拜由整頁部落自己接著開。
    private func openForShot() async {
        guard LaunchOptions.tribeShot else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        if canShow {
            cover = true
        }
    }
}
