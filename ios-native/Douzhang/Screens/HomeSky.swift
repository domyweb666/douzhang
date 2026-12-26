import SwiftUI

/// 首頁四態共用的版面（介面改版 DD2）：上面是天空那一塊（牌子、物資條、那句話、大時間、換什麼那一行），
/// 後面是部落的場景，最下面是土層操作列。場景只鋪到土層的上緣：營火與村民那一排不會被土層蓋住。
/// 天空那一塊的框往後送給場景算地平線（TribeSkylineKey），四態用同一個算法，換態時地不會跳。
/// front 疊在場景前面、一樣拿得到那個框：鈴響時「今天」那條。其他三態沒有這一層。
/// 天空上空白處的點擊要落到後面的地塊，所以這裡的容器不加 contentShape、不加底色。
struct HomePage<Sky: View, Back: View, Front: View, Deck: View>: View {
    @ViewBuilder var sky: Sky
    @ViewBuilder var back: (Anchor<CGRect>?) -> Back
    @ViewBuilder var front: (Anchor<CGRect>?) -> Front
    @ViewBuilder var deck: Deck
    /// 「下一樣」那一顆多高：場景的太陽與雲要讓開它
    @State private var goalTall = CGFloat.zero

    var body: some View {
        VStack(spacing: .zero) {
            sky
                .padding(.top, Tokens.Space.m)
                .padding(.horizontal, Tokens.PixelHome.sideShift)
                .anchorPreference(key: TribeSkylineKey.self, value: .bounds) { $0 }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .backgroundPreferenceValue(TribeSkylineKey.self) { back($0) }
                .overlayPreferenceValue(TribeSkylineKey.self) { front($0) }
            SoilDeck { deck }
                .padding(.horizontal, -Tokens.Layout.screenMargin)
        }
        .onPreferenceChange(HomeGoalTallKey.self) { [$goalTall] tall in
            $goalTall.wrappedValue = tall
        }
        .environment(\.homeGoalTall, goalTall)
        // 這一頁不捲動：字再放大，天空那一塊會把地面擠到沒有
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

extension HomePage where Front == EmptyView {
    /// 前面沒有東西的那幾態
    init(
        @ViewBuilder sky: () -> Sky,
        @ViewBuilder back: @escaping (Anchor<CGRect>?) -> Back,
        @ViewBuilder deck: () -> Deck
    ) {
        self.init(sky: sky, back: back, front: { _ in EmptyView() }, deck: deck)
    }
}

/// 地平線放在哪：純算。
enum HomeSkyline {
    /// sky 是天空那一塊的框、height 是場景多高（都是場景自己的座標）、ground 是地面原本要多高。
    /// 地面先拿原本的大小（一格才會是整數點、跟介面的線一樣粗）；
    /// 天空那一塊放不下（小手機、字放大）才往下讓，地面跟著變矮。
    /// rise 是佈景最高的那樣比地平線高幾格（PixelDecor.rise）：樹與城門不能壓到最下面那行字。
    /// 地面變矮時一格也跟著變小，所以是地面加佈景一起分剩下的高度。
    static func horizon(sky: CGRect, height: CGFloat, ground: CGFloat, rise: Int = 0) -> CGFloat {
        let usual = max(height - ground, sky.maxY + Tokens.TribePage.skyGap)
        guard rise > 0 else { return usual }
        let free = height - (sky.maxY - Tokens.PixelHome.lineSlack)
        let share = CGFloat(rise) / CGFloat(Tokens.TribeArt.fieldRows)
        return max(usual, height - free / (1 + share))
    }

    /// 計時中與鈴響時場景的格子：地平線照天空那一塊的框算，排幾排照時代與擺法。
    /// 場景與它前面「今天」那條都拿這一份，兩邊才對得上。部落還沒算好或關掉（shot 是 nil）當石器時代。
    static func grid(
        sky: CGRect,
        size: CGSize,
        displayScale: CGFloat,
        shot: TribeSnapshot?
    ) -> PixelFieldGrid {
        let era = shot?.era ?? .stone
        return PixelFieldGrid(
            size: size,
            horizonY: horizon(sky: sky, size: size, displayScale: displayScale, era: era),
            displayScale: displayScale,
            rows: TribeLand.shownRows(era: era, plots: shot?.plots ?? [])
        )
    }

    static func horizon(
        sky: CGRect,
        size: CGSize,
        displayScale: CGFloat,
        era: TribeEra
    ) -> CGFloat {
        horizon(
            sky: sky,
            height: size.height,
            ground: PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale),
            rise: PixelArtScenery.decor(era).rise
        )
    }

    /// 待機與休息時太陽與雲的腳在哪（場景的座標）：放在大時間那一排的左右兩邊，那裡沒有字。
    /// goal 是「下一樣」那一顆連留白多高：它在換什麼那一行下面，不扣掉的話太陽與雲會落到那一行的高度。
    static func clockFoot(sky: CGRect, goal: CGFloat = .zero) -> CGFloat {
        let line = Tokens.Shape.tapMin + Tokens.PixelHome.clockGap
        return sky.maxY - goal - line - Tokens.PixelHome.sunDrop
    }
}

/// 這一趟走完會換到幾份：純算，用的是部落自己的算法（每日上限、技術多給的都算進去）。
enum HomeYield {
    /// 試算用的那一趟的編號
    private static let probe = "home-yield-probe"

    /// 要試算的那一趟：哪個標籤、多長、記在哪一天、到點的時刻
    struct Trip {
        var typeId: String
        var len: Double
        var dayKey: String
        var keptAt: Millis
    }

    /// 計時中（或響了）的那一趟要試算的樣子：長度是原本的加延長的，跟收下時記進紀錄的分鐘數一樣
    /// （鈴響頁 PixelBellGain 同一個算法）；記在開始那一天、到點的時刻。typeId 給查過還在的那個標籤。
    static func trip(of run: FocusRun, typeId: String) -> Trip {
        Trip(
            typeId: typeId,
            len: run.len + run.flowMin,
            dayKey: Machine.dayKey(of: run),
            keptAt: run.endAt
        )
    }

    /// 假裝這一趟已經收下，看那個標籤的累計多了幾份。今天的物資領完了回 0。
    static func amount(_ state: AppState, tree: TreeLog, trip: Trip) -> Int {
        guard trip.len.isFinite, trip.len > 0 else { return 0 }
        var next = state
        next.days[trip.dayKey, default: DayRecord()].beans.append(Bean(
            keptAt: trip.keptAt,
            typeId: trip.typeId,
            len: trip.len,
            clue: "",
            notes: [],
            pings: [],
            flow: 0,
            id: probe
        ))
        let before = Tribe.earned(state, tree: tree)[trip.typeId] ?? 0
        let after = Tribe.earned(next, tree: tree)[trip.typeId] ?? 0
        return max(0, after - before)
    }
}

/// 最上面那一排牌子的位子。待機與休息的牌子（時代、科技樹）由 HomeTribe 疊上去，這裡只讓出一樣高的空。
struct HomePlateRoom: View {
    var body: some View {
        PixelPlate { Text(verbatim: "") }
            .hidden()
            .accessibilityHidden(true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 物資條的位子。部落關掉、還沒算好、一樣物資都沒有就不佔位子。
/// 計時中不顯示（isHidden），可是位子留著：地平線才會跟待機同一個高度。
struct HomeStockSlot: View {
    var isHidden = false
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        if let book, book.isOn, let stocks = desk?.snapshot?.stocks {
            TribeStockRow(stocks: stocks, bump: desk?.bump)
                .padding(.top, Tokens.PixelHome.rowGap)
                .opacity(isHidden ? 0 : 1)
                .accessibilityHidden(isHidden)
        }
    }
}

/// 大時間下面那一行的樣子：標籤色的色塊加一句話。
struct HomeLine: View {
    var color: Color?
    var text: String

    var body: some View {
        HStack(spacing: Tokens.Layout.item) {
            if let color {
                PixelSwatch(color: color)
            }
            Text(text)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 那一行下面再小一階的字（只這一趟、提早做完了、進了新時代）。
struct HomeNote: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 這一趟換什麼：待機「專注 25 分，換穀子 25 份」、專注中「走完換穀子 25 份」。
/// 部落關掉、算出來是 0 份（今天的物資領完了）就不顯示。不讀時鐘：紀錄、標籤、長度變了才重算。
struct HomeYieldLine: View {
    var type: TagType
    var len: Double
    /// 計時中的那一趟；待機是 nil
    var run: FocusRun?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?

    var body: some View {
        if let book, book.isOn {
            let amount = found(tree: book.tree)
            if amount > 0 {
                HomeLine(color: Tokens.Tomato.fill(model.state.tint(of: type)), text: text(amount))
            }
        }
    }

    /// 計時中：延長過的那一段也算（HomeYield.trip），數字才跟鈴響頁收下時寫的一樣。
    private func found(tree: TreeLog) -> Int {
        if let run {
            let trip = HomeYield.trip(of: run, typeId: type.id)
            return HomeYield.amount(model.state, tree: tree, trip: trip)
        }
        let trip = HomeYield.Trip(
            typeId: type.id,
            len: len,
            dayKey: model.todayKey,
            keptAt: TimeText.nowMillis() + len * Params.msPerMinute
        )
        return HomeYield.amount(model.state, tree: tree, trip: trip)
    }

    private func text(_ amount: Int) -> String {
        let goods = TribeRule.goods(TribeRule.god(type.id))
        guard run == nil else { return WordsPixelHome.focusYield(goods: goods, amount: amount) }
        return WordsPixelHome.idleYield(tag: type.name, len: len, goods: goods, amount: amount)
    }
}

/// 部落在設定裡關掉時首頁後面那一層：沒有場景，鋪中階的羊皮紙（往外撐掉頁面的內距、上到狀態列後面）。
struct HomePlainBack: View {
    var body: some View {
        Tokens.Pixel.parch
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .top)
            .accessibilityHidden(true)
    }
}
