import SwiftUI

/// 地窖的倉庫（GG6，稿子 B-store）：最上面一排換這一段（‹ 這週 ›、週｜月），下面幾張面板：
/// 這週進倉、每一種物資離下一樣多遠、神諭、村民帶回來的（有才出現）、這兩週記了什麼。
/// 只陳述，不跟上一段比；0 的都不寫。部落關掉只剩專注那幾樣（第二張與精怪不出現，神諭改叫週報）。
/// 數字都是現成算好的：Stats、PixelRackGot、CellarStock、Tribe.oracle、Insights，這裡只畫。
struct CellarStore: View {
    /// 紀錄與「換到」的那份資料：地窖外面拿著，進出地窖、換分頁不重算
    var seen: RackSeen
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @State private var range = StatsRange.week
    /// 正在看的那段裡的一天；空的＝還沒翻過，就是今天
    @State private var picked = ""

    var body: some View {
        let shown = seen.refreshed(from: model, book: book, inView: true)
        let today = shown.todayKey
        let selected = picked.isEmpty ? today : picked
        let reach = StoreReach(range: range, selected: selected, todayKey: today)
        let keys = Stats.rangeDays(range, selected: selected)
        let result = Stats.stats(shown.state, keys: keys)
        let shot = book?.isOn == true ? desk?.snapshot : nil
        ScrollView {
            VStack(spacing: Tokens.Store.panelGap) {
                StoreHead(reach: reach, onRange: { range = $0 }, onShift: { shift($0, selected) })
                    .modifier(StrataLate(row: 1))
                    .modifier(StrataRoomFade())
                StoreIncome(
                    state: shown.state,
                    got: shown.got,
                    reach: reach,
                    keys: keys,
                    result: result
                )
                .modifier(StrataLate(row: 2))
                if let shot {
                    StoreStocks(
                        rows: rows(shot, got: shown.got, keys: keys, result: result),
                        state: shown.state,
                        span: reach.span
                    )
                    .modifier(StrataLate(row: 3))
                }
                if let oracle = oracle(shot, state: shown.state) {
                    StoreOracle(oracle: oracle, seen: seen)
                        .modifier(StrataLate(row: 4))
                }
                if shot != nil, let rares = shown.got?.sacks.rares, !rares.isEmpty {
                    StoreRares(rares: rares)
                        .modifier(StrataLate(row: 5))
                }
                if !LaunchOptions.statsRares {
                    StoreJots(state: shown.state, spirits: shot?.spirits ?? [])
                        .modifier(StrataLate(row: 5))
                }
            }
            .padding(.horizontal, Tokens.Cellar.side)
            .background(PromptTouches())
        }
        .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
        .scrollIndicators(.hidden)
        // 開發版截圖走查才會捲到最下面；正式 build 一律從上面開始
        .defaultScrollAnchor(LaunchOptions.statsEnd ? .bottom : nil)
    }

    /// 上週那一張。部落開著照部落算好的；關掉也留著，不然買了週報的人沒有地方進去。
    private func oracle(_ shot: TribeSnapshot?, state: AppState) -> TribeOracle? {
        book?.isOn == true ? shot?.oracle : Tribe.oracle(state, now: TimeText.nowMillis())
    }

    /// 每種物資那幾列：這一段進的跟第一張的「換到」同一個算法（PixelRackGot），對不上帳就整份不給。
    private func rows(
        _ shot: TribeSnapshot,
        got: PixelRackGot?,
        keys: [String],
        result: StatsResult
    ) -> [CellarStock] {
        var gains: [String: Int]?
        if let got {
            gains = shot.stocks.reduce(into: [String: Int]()) { sums, stock in
                sums[stock.id] = got.total(keys, goods: stock.goods)
            }
        }
        let minutes = result.tags.reduce(into: [String: Double]()) { sums, tag in
            sums[tag.type.id, default: 0] += tag.minutes
        }
        return CellarStock.rows(shot, gains: gains, minutes: minutes)
    }

    private func shift(_ step: Int, _ selected: String) {
        withAnimation(Tokens.Motion.change) {
            picked = RackCalendar.shiftPeriod(range.view, selected: selected, step: step)
        }
    }
}

/// 倉庫正在看哪一段：叫什麼、句子怎麼開頭、還能不能往後翻。
struct StoreReach {
    var range: StatsRange
    var selected: String
    var todayKey: String

    var atToday: Bool {
        RackCalendar.reachesToday(range.view, selected: selected, todayKey: todayKey)
    }

    /// 這週、這個月，翻到以前就是那一段的名字
    var name: String {
        if range == .month {
            return atToday ? Words.thisMonth : Words.monthTitle(selected)
        }
        return atToday ? Words.thisWeek : Words.weekOf(DayKeys.weekStart(selected))
    }

    var span: WordsStore.Span {
        if range == .month {
            return atToday ? .thisMonth : .pastMonth
        }
        return atToday ? .thisWeek : .pastWeek
    }
}

/// 最上面那一排，直接寫在土色上：左邊 ‹ 這週 ›，右邊週、月兩顆。
struct StoreHead: View {
    var reach: StoreReach
    var onRange: (StatsRange) -> Void
    var onShift: (Int) -> Void

    var body: some View {
        HStack(spacing: .zero) {
            arrow(.back, label: Words.prevPeriodA11y) { onShift(-1) }
            Text(reach.name)
                .font(Tokens.Store.headFont)
                .foregroundStyle(Tokens.Store.onSoil)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Cellar.goalShrink)
            arrow(.forth, label: Words.nextPeriodA11y) { onShift(1) }
                .opacity(reach.atToday ? Tokens.Store.arrowOff : 1)
                .disabled(reach.atToday)
            Spacer(minLength: Tokens.Store.rowGap)
            HStack(spacing: Tokens.Store.pickGap) {
                pick(.week, label: Words.viewWeek)
                pick(.month, label: Words.viewMonth)
            }
            .fixedSize()
        }
        // 這一排不換行：字放到最大會比螢幕寬，到這一級為止（跟上面那一排牌子一樣）
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func arrow(
        _ kind: PixelRackGlyph.Kind,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            PixelRackGlyph(kind: kind)
                .fill(Tokens.Store.onSoil)
                .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                .frame(width: Tokens.Shape.tapMin, height: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(label)
    }

    private func pick(_ target: StatsRange, label: String) -> some View {
        let isOn = reach.range == target
        return Button {
            onRange(target)
        } label: {
            Text(label)
                .font(isOn ? Tokens.Store.pickFontOn : Tokens.Store.pickFont)
                .foregroundStyle(isOn ? Tokens.Pixel.onMain : Tokens.Pixel.ink)
                .padding(.horizontal, Tokens.Store.pickPad)
                .frame(minHeight: Tokens.Store.pickTall)
                .pixelFrame(
                    fill: isOn ? Tokens.Pixel.main : Tokens.Pixel.parchLo,
                    unit: Tokens.Pixel.unitSmall
                )
                // 畫得比手指矮，按得到的範圍補到夠高
                .frame(minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// 倉庫的一張面板：亮階紙的像素框，上面是標題，標題右邊可以放一個小牌子。
struct StoreCard<Content: View>: View {
    var title: String
    var isFresh = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            HStack(spacing: Tokens.Store.rowGap) {
                Text(title)
                    .font(Tokens.Store.titleFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: .zero)
                if isFresh {
                    TribeNewTag()
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Tokens.Store.pad)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
    }
}

/// 第一張「這週進倉」：專注、收下、換到三格與長條（原本分析的那兩塊），最下面一格「你平常一天」。
/// 這一段沒有紀錄就只寫一句。換到對不上帳、0 份、部落關掉時那一格不出現（StatsPanel.numbers）。
struct StoreIncome: View {
    var state: AppState
    var got: PixelRackGot?
    var reach: StoreReach
    var keys: [String]
    var result: StatsResult

    var body: some View {
        StoreCard(title: WordsStore.title(reach.span)) {
            if result.beans == 0 {
                Text(Words.statsEmpty)
                    .font(Tokens.Store.bodyFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .padding(.top, Tokens.Store.titleGap)
            } else {
                PixelRackStats(stats: panel.numbers(result, keys: keys))
                    .padding(.top, Tokens.Store.titleGap)
                panel.chart(result)
                    .padding(.top, Tokens.Store.chartTop)
                if let usual = Insights.usualShown(state, todayKey: reach.todayKey) {
                    StoreUsual(text: Words.usual(usual))
                }
            }
        }
    }

    /// 只借原本分析的兩小塊（三格數字、長條），不掛整頁
    private var panel: StatsPanel<EmptyView> {
        StatsPanel(
            state: state,
            got: got,
            range: reach.range,
            selected: reach.selected,
            todayKey: reach.todayKey,
            period: reach.name
        ) {
            EmptyView()
        }
    }
}

/// 第一張最下面那一格：左邊「你平常一天」，右邊「3 到 4 趟」。日子不夠連分隔線都沒有。
struct StoreUsual: View {
    var text: String

    var body: some View {
        VStack(spacing: Tokens.Store.usualPad) {
            PixelDivider()
            HStack(spacing: Tokens.Store.rowGap) {
                Text(Words.usualTitle)
                    .font(Tokens.Store.smallFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                Spacer(minLength: .zero)
                PixelRackFigure(text: text, cell: Tokens.Pixel.digitSmall)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.top, Tokens.Store.usualTop)
    }
}
