import SwiftUI

/// 天空那一塊的框往後送給背景的部落（HomePage）：三態都用它算地平線（HomeSkyline）。
struct TribeSkylineKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// 首頁上跟部落有關的那一層：左上的時代牌子（待機與休息，點了開日記半頁）、右上的「科技樹」牌子、
/// 最上面那句話與選地模式那一條、休息時開的整頁部落，還有什麼時候重算（紀錄、標籤、地塊、樹、開關變了）。
/// 部落的場景本身在待機那頁的背景（HomeTribeBack）。
/// 設定裡把部落關掉，這一層什麼都不畫。開始計時、響了：半頁、日記、樹頁、整頁、選地模式全部收掉。
/// 日記掛在時代鈕、整頁部落掛在這裡、地塊的半頁、樹頁與精怪的說明各掛在後面一塊看不見的底上，
/// 各在不同的 View 上才不會互相擋。計時中後面的場景在 HomeTribeDawn（HomeScreen 掛的），
/// 所以紀錄變了照樣重算（refresh 不看現在是哪一態）；兩顆鈕與那句話計時中不顯示。
struct HomeTribe: ViewModifier {
    var desk: TribeDesk
    /// 整頁部落開著（休息畫面那張卡打開的，所以開關由 HomeScreen 拿著）
    @Binding var cover: Bool
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @State private var diary = false

    /// 只有待機與休息進得去部落與樹
    private var canShow: Bool {
        guard let book, book.isOn else { return false }
        return model.phase == .idle || model.phase == .rest
    }

    /// 首頁自己的部落看得到（待機、整頁部落沒蓋著）：那句話與選地那一條才畫在這裡
    private var isFront: Bool {
        model.phase == .idle && !cover
    }

    func body(content: Content) -> some View {
        watched(layered(content))
    }

    private func layered(_ content: Content) -> some View {
        content
            .environment(desk)
            .overlay(alignment: .topLeading) { eraChip }
            .overlay(alignment: .topTrailing) { treePill }
            // 休息畫面的卡片自己會講這趟換到什麼；整頁部落有自己的那一條
            .overlay(alignment: .top) { topLines }
            .background { HomePlotHost(desk: desk, presents: canShow && !cover) }
            .background { spiritHost }
            .background { treeHost }
            .fullScreenCover(isPresented: $cover) {
                TribeScreen().environment(desk)
            }
    }

    private func watched(_ view: some View) -> some View {
        view
            // 整頁部落開或關：說明半頁跟著收，不會關掉整頁之後在首頁再跳出來一次。
            // 休息時關掉整頁，首頁沒有地可以選，選地模式一起收
            .onChange(of: cover) { _, opens in
                desk.met = nil
                if !opens, model.phase != .idle {
                    desk.stopPlacing()
                }
            }
            .onChange(of: model.state.days, initial: true) { _, _ in refresh() }
            .onChange(of: model.state.settings.types) { _, _ in refresh() }
            .onChange(of: book?.plots) { _, _ in refreshBook() }
            .onChange(of: book?.tree) { _, _ in refreshBook() }
            // 別台拆光了：地塊一樣是空的，只有時刻變，新手的價錢要跟著收掉
            .onChange(of: book?.guideMarks) { _, _ in refreshBook() }
            // 以前地圖多搬回來的物資從出門紀錄算：別台合進來就跟著重算
            .onChange(of: trips?.sheet) { _, _ in refreshBook() }
            .onChange(of: book?.isOn) { _, _ in refresh() }
            // 中的小工具上面那張部落小圖：部落看起來不一樣了才重畫（WidgetShelf 自己比）
            .onChange(of: widgetLook, initial: true) { _, _ in paintWidget() }
            .onChange(of: model.loaded) { _, _ in paintWidget() }
            .onChange(of: canShow) { _, can in
                if !can {
                    closeAll()
                }
            }
            .task { await openForShot() }
    }

    /// 時代牌子與它開的日記半頁。日記自己帶標題與關閉鈕。待機與休息都有（介面改版 DD2 起休息左上不再是標籤）。
    private var eraChip: some View {
        ZStack {
            if canShow, let era = desk.snapshot?.era {
                PixelPlate(action: { diary = true }, label: {
                    Text(WordsTribe.eraName(era))
                    PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
                })
                .accessibilityLabel(WordsTribeUI.eraChipSpoken(era))
                .modifier(HomePlateSpot())
            }
        }
        .sheet(isPresented: $diary) { diarySheet }
    }

    /// 右上的「科技樹」牌子：有點得起的節點時後面帶一個點陣數字。不是紅色、不閃、不震。
    @ViewBuilder private var treePill: some View {
        if canShow, let shot = desk.snapshot {
            let ready = shot.tree.ready
            PixelPlate(action: { desk.tree.open(at: nil) }, label: {
                PixelGlyphView(kind: .tree, size: Tokens.PixelHome.glyphSmall)
                Text(WordsTree.title)
                if ready >= 1 {
                    HomeTreeCount(ready: ready)
                }
            })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WordsTree.pillSpoken(ready: ready))
            .accessibilityAddTraits(.isButton)
            .modifier(HomePlateSpot())
        }
    }

    /// 選地模式那一條（不會自己消失）在上，那句話在下。往下讓開左右上角那一排膠囊。
    private var topLines: some View {
        VStack(spacing: Tokens.Layout.item) {
            if isFront, !desk.tree.isOpen, let line = desk.placingLine {
                TribePlantBar(text: line) { desk.stopPlacing() }
            }
            // 休息那頁只有新手蓋第一樣時點得到地，點到還沒開的排要看得到那句話
            TribeToastLine(toast: isFront || (desk.asksForPlot && !cover) ? desk.toast : nil)
        }
        .padding(.top, Tokens.TribePage.toastDrop)
    }

    /// 點精怪開的說明半頁掛在這裡。整頁部落開著時由整頁自己開（TribeScreen）。
    private var spiritHost: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .modifier(TribeMeetSheet(desk: desk, presents: !cover))
    }

    /// 樹頁自己掛一個看不見的底。整頁部落開著時由整頁自己開（TribeScreen），這一個不開。
    private var treeHost: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .fullScreenCover(isPresented: treeOpen, onDismiss: afterTree) {
                TreeScreen().environment(desk)
            }
    }

    private var treeOpen: Binding<Bool> {
        Binding(
            get: { desk.tree.isOpen && !cover },
            set: { opens in
                if !opens, !cover {
                    desk.tree.isOpen = false
                }
            }
        )
    }

    /// 從休息開的樹選了要蓋的那一棟：樹頁收好了才開整頁部落去選地。
    /// 一個還沒收就開下一個，系統會丟掉後面那個（HomeTrip.wholeHost 的做法）。待機就在首頁的部落選。
    private func afterTree() {
        if desk.placing, model.phase == .rest {
            cover = true
        }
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

    /// 小工具那張部落小圖要畫的樣子；部落關著、還沒算好是 nil（小工具自己畫天、地、營火）。
    private var widgetLook: WidgetSceneLook? {
        guard let book, book.isOn else { return nil }
        return desk.snapshot.map { WidgetSceneLook($0) }
    }

    /// 剛開 app 檔還沒讀完、部落還沒算好時不動：不然會先把上次畫好的圖換成空地，桌面閃一下。
    private func paintWidget() {
        guard model.loaded, let book, !book.isOn || desk.snapshot != nil else { return }
        model.widgets.paint(widgetLook)
    }

    /// 重算一次；待機時順便看剛收下的那趟要不要講（響了很久才收，收下直接回待機）。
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

    /// 在部落裡蓋東西、在樹上點亮的當下已經算過一次，不再算第二次。
    private func refreshBook() {
        if let book, desk.isFresh(book, sheet: trips?.sheet) {
            return
        }
        refresh()
    }

    private func closeAll() {
        desk.leftHome(model.phase)
        diary = false
        cover = false
        desk.closeAll()
    }
}

/// 開發版截圖走查。
extension HomeTribe {
    /// 開發版截圖走查：排版好了再開，跟用手點同一條路。
    /// 休息那頁沒有地：部落的畫面一律先開整頁部落，裡面的由它接著開（TribeScreen）。
    /// 新手要蓋第一樣時例外，直接在休息那頁開。
    private func openForShot() async {
        guard LaunchOptions.tribeShot || LaunchOptions.treePage != nil else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        guard canShow else { return }
        let asksWhole = LaunchOptions.tribeCover || LaunchOptions.tribeSwap
        if let page = LaunchOptions.treePage {
            desk.tree.open(at: page.key(in: desk.snapshot?.tree))
        } else if LaunchOptions.tribePlanting {
            await plantForShot()
        } else if asksWhole || desk.opensWhole(model.phase) {
            cover = true
        } else {
            openOnHome()
        }
    }

    private func openOnHome() {
        if LaunchOptions.tribeDiary {
            diary = true
        }
        if let plot = LaunchOptions.tribePlot {
            desk.tap(plot)
        }
        if LaunchOptions.tribeWorship {
            desk.pose()
        }
    }

    /// 截圖走查的選地模式：挑第一棟會蓋、地上還沒有的。休息時照真的那條路走一次：
    /// 先開樹頁，再收掉，等它收好由 afterTree 開整頁部落（規格風險 10 的三層）。
    private func plantForShot() async {
        let cells = desk.snapshot?.tree.lines.flatMap(\.trunk) ?? []
        guard let cell = cells.first(where: { $0.state == .learned }) else { return }
        guard model.phase == .rest else {
            desk.tree.planting = cell.node
            return
        }
        desk.tree.open(at: .node(cell.node))
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle * 2))
        desk.tree.planting = cell.node
        desk.tree.isOpen = false
    }
}

/// 最上面那一排牌子放在哪：跟天空那一塊同一個上緣、同樣往外推到離螢幕邊 16 點（HomePage）。
/// 字再放大，左右兩顆會碰在一起。
struct HomePlateSpot: ViewModifier {
    func body(content: Content) -> some View {
        content
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.top, Tokens.Space.m)
            .padding(.horizontal, Tokens.PixelHome.sideShift)
    }
}

/// 科技樹牌子上「有幾樣點得起」那一顆：線色的小方塊裡一個點陣數字。
struct HomeTreeCount: View {
    var ready: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let cell = typeSize.isAccessibilitySize ? Tokens.Pixel.digitMid : Tokens.Pixel.digitSmall
        PixelDigits(text: String(ready), cell: cell, color: Tokens.Pixel.parch)
            .padding(.vertical, cell)
            .padding(.horizontal, cell * 2)
            .background(Tokens.Pixel.line)
    }
}
