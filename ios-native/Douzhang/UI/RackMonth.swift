import SwiftUI

/// 番茄架的月檢視（照蒜日子 CalendarScreen 的 weekScroll 與 WeekBlock）：星期列，下面一週一週上下捲。
/// 有番茄的週攤成一張卡，一顆一個標籤色方塊；沒番茄的週收成一行，只剩日期與色點（多米 12-13 代決）。
/// 點一天，那週正下方展開當天面板；再點一次或按面板右上收合。點面板裡的一列開那天的收據。
/// 一打開停在今天那週；換月不用箭頭，上下捲就到。
/// 介面改版 DD7：只換每一週裡面的長相（像素框、點陣數字的日期、沒有圓角的方塊），捲動與回報的做法一行沒動。
struct RackMonthView: View {
    var state: AppState
    var todayKey: String
    /// 每一趟換到幾份；nil 就不寫
    var got: PixelRackGot?
    /// 展開面板的那天；nil 是都沒展開
    var openKey: String?
    var scroll: RackScroll
    var onToggle: (String) -> Void
    var onOpenDay: (String) -> Void

    var body: some View {
        let weeks = RackWeeks.weeks(state, todayKey: todayKey)
        VStack(spacing: Tokens.Layout.item) {
            weekdayHeader
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Tokens.RackGrid.weekGap) {
                        ForEach(weeks) { week in
                            block(week)
                        }
                    }
                }
                .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
                .scrollIndicators(.hidden)
                // 點開的面板超出畫面才捲，捲到剛好露出整塊；本來就看得到的不動
                .onChange(of: openKey) { _, key in
                    guard let key else { return }
                    withAnimation(Tokens.Motion.change) {
                        proxy.scrollTo(RackWeekBlock.panelID(DayKeys.weekStart(key)))
                    }
                }
                .onChange(of: scroll.jumps) {
                    withAnimation(Tokens.Motion.transition) {
                        proxy.scrollTo(scroll.target, anchor: .top)
                    }
                }
                // 不用 scrollPosition 記最上面那週：週的高度是估的，它一邊記一邊改捲動位置，
                // 計時中作廢半頁一帶出鍵盤就兩週來回跳、整個 app 停住（12-22）。改由每週自己回報
                .task { await settle(proxy) }
            }
        }
        .padding(.horizontal, -Tokens.RackGrid.pull)
    }

    private func block(_ week: RackWeek) -> some View {
        RackWeekBlock(
            week: week,
            state: state,
            todayKey: todayKey,
            got: got,
            openKey: openKey,
            onToggle: onToggle,
            onOpenDay: onOpenDay
        )
        // 最上面、最下面看得到哪週：每一週自己回報露出來了沒（露一點點也算），只有變了才回報
        .onGeometryChange(for: Bool.self) { proxy in
            guard let viewport = proxy.bounds(of: .scrollView) else { return false }
            return viewport.maxY > 0 && viewport.minY < proxy.size.height
        } action: { isShown in
            scroll.visibility(week.id, isShown: isShown)
        }
        // 跳得遠時這週直接被拿掉，不一定先回報捲出去了
        .onDisappear { scroll.visibility(week.id, isShown: false) }
    }

    /// 星期列，週一開頭（照番茄帳原本的設定）。
    private var weekdayHeader: some View {
        HStack(spacing: Tokens.RackGrid.gap) {
            ForEach(Words.weekdayShort, id: \.self) { name in
                Text(name)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, Tokens.RackGrid.margin)
        .padding(.top, Tokens.Layout.item)
        .accessibilityHidden(true)
    }

    /// 剛進月曆時上面那些收成一行的週高度還沒量好，捲到今天那週會差半列（照蒜日子 settleFirstScroll）。
    /// 先捲過去，等排好再捲兩次；停好之前各週回報的不算數，停好才開始跟著記最上面那週。
    private func settle(_ proxy: ScrollViewProxy) async {
        guard let week = scroll.settleTarget(todayKey: todayKey) else { return }
        proxy.scrollTo(week, anchor: .top)
        for wait in [Params.rackSettleMs, Params.rackSettleGapMs] {
            try? await Task.sleep(for: .milliseconds(wait))
            guard !Task.isCancelled else { return }
            proxy.scrollTo(week, anchor: .top)
        }
        try? await Task.sleep(for: .milliseconds(Params.rackSettleGapMs))
        guard !Task.isCancelled else { return }
        scroll.follow()
    }
}

/// 一週：攤開或收成一行；點開的那天在這週，下面多一塊當天面板。
struct RackWeekBlock: View {
    var week: RackWeek
    var state: AppState
    var todayKey: String
    var got: PixelRackGot?
    var openKey: String?
    var onToggle: (String) -> Void
    var onOpenDay: (String) -> Void

    /// 當天面板的代號，捲過去時用。照週不照天：同一週換點別天是同一塊，只換內容
    static func panelID(_ weekStart: String) -> String {
        "panel" + weekStart
    }

    var body: some View {
        VStack(spacing: Tokens.Layout.item) {
            HStack(alignment: .top, spacing: Tokens.RackGrid.gap) {
                ForEach(week.days, id: \.key) { day in
                    dayButton(day)
                }
            }
            .padding(.top, week.isOpen ? Tokens.Layout.item : .zero)
            .padding(.bottom, week.isOpen ? Tokens.Layout.group : .zero)
            .background {
                if week.isOpen {
                    // 線畫在左右往外一條線寬的地方：七欄的寬度跟收起的週一樣，上下的線落在原本的留白裡
                    PixelFrame(fill: Tokens.Pixel.parchHi).padding(.horizontal, -Tokens.Pixel.unit)
                }
            }
            .padding(.horizontal, Tokens.RackGrid.margin)
            if let openKey, let day = week.days.first(where: { $0.key == openKey }) {
                RackDayPanel(
                    day: day,
                    state: state,
                    got: got,
                    onClose: { onToggle(openKey) },
                    onOpen: { onOpenDay(day.key) }
                )
                .padding(.horizontal, Tokens.RackGrid.margin)
                .id(Self.panelID(week.id))
            }
        }
    }

    /// 一天一格：日期，攤開的週下面是方塊，收起的週是色點。還沒到的日子不能點（不會有番茄）。
    private func dayButton(_ day: RackDay) -> some View {
        let isFuture = day.key > todayKey
        let isOpen = openKey == day.key
        return Button {
            onToggle(day.key)
        } label: {
            VStack(spacing: week.isOpen ? Tokens.RackGrid.gap : Tokens.RackGrid.dotGap) {
                RackDayNumber(key: day.key, todayKey: todayKey, isOpen: isOpen, small: !week.isOpen)
                if week.isOpen {
                    RackChips(day: day, state: state)
                } else {
                    RackDots(day: day, state: state)
                }
            }
            .frame(
                maxWidth: .infinity,
                minHeight: Tokens.Shape.tapMin,
                alignment: week.isOpen ? .top : .center
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .disabled(isFuture)
        .accessibilityLabel(Words.rackDayA11y(day.key, beans: day.beans))
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }
}

/// 日期（點陣數字）：今天是主色實心的方塊，點開的那天多一圈選取框；過去的淡一階。
/// 攤開的週最少 30 點、收起的週 26 點；每月 1 號前面多一段小的「12/」（一格 1 點）。
/// 讀屏由外面那顆鈕念整句，這裡略過。
struct RackDayNumber: View {
    var key: String
    var todayKey: String
    var isOpen: Bool
    var small: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let parts = PixelRackText.cell(Words.rackCell(key))
        let isToday = key == todayKey
        let side = small ? Tokens.RackGrid.dayCircleSmall : Tokens.RackGrid.dayCircle
        // 字級放大時日期畫大一階；前面帶「12/」的那一格放不下，照舊
        let isBig = typeSize >= .xxLarge && parts.lead.isEmpty
        let ink = isToday
            ? Tokens.Pixel.onMain
            : (key < todayKey ? Tokens.Pixel.inkSub : Tokens.Pixel.ink)
        HStack(alignment: .bottom, spacing: Tokens.PixelRack.leadGap) {
            if !parts.lead.isEmpty {
                PixelDigits(text: parts.lead, cell: Tokens.PixelRack.digitTiny, color: ink)
            }
            PixelDigits(
                text: parts.day,
                cell: isBig ? Tokens.Pixel.digitMid : Tokens.Pixel.digitSmall,
                color: ink
            )
        }
        .padding(.horizontal, Tokens.RackGrid.gap)
        .frame(minWidth: side, minHeight: side)
        .background(isToday ? Tokens.Pixel.main : .clear)
        .overlay(
            Rectangle().strokeBorder(
                isOpen ? Tokens.Pixel.pick : .clear,
                lineWidth: Tokens.RackGrid.ring
            )
        )
        .accessibilityHidden(true)
    }
}

/// 攤開的週一格：一趟一個標籤色方塊寫標籤名（一圈線、沒有圓角），作廢是虛線框不填色；最多 5 個，再多寫「還有 N 趟」。
struct RackChips: View {
    var day: RackDay
    var state: AppState

    var body: some View {
        let shown = day.items.prefix(Params.rackChipsMax)
        let more = day.items.count - shown.count
        VStack(spacing: Tokens.RackGrid.gap) {
            ForEach(Array(shown.enumerated()), id: \.offset) { entry in
                chip(entry.element)
            }
            if more > 0 {
                Text(Words.rackMore(more))
                    .font(Tokens.Fonts.tab)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.RackGrid.moreShrink)
            }
        }
        .padding(.horizontal, Tokens.Shape.hairline)
    }

    private func chip(_ item: TimelineItem) -> some View {
        let type = Machine.typeOf(state, item.typeId)
        let isVoid = item.kind == .voided
        let shade = state.tint(of: type)
        return Text(type.name)
            .font(Tokens.Fonts.chipSmall)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(Tokens.RackGrid.chipShrink)
            .foregroundStyle(isVoid ? Tokens.Pixel.inkSub : Tokens.Tomato.onMuted(shade))
            .padding(.vertical, Tokens.RackGrid.chipPadV)
            // 左右多讓一條線寬；上下的線落在原本的留白裡，方塊一樣高
            .padding(.horizontal, Tokens.RackGrid.chipPadH + Tokens.Pixel.unitSmall)
            .frame(maxWidth: .infinity)
            .background(PixelRackTile(fill: isVoid ? nil : Tokens.Tomato.mutedFill(shade)))
    }
}

/// 收成一行的週一格：最多 4 個小方點。收下的是標籤色實心，作廢是空心框（收起的週只會有作廢）。
struct RackDots: View {
    var day: RackDay
    var state: AppState

    var body: some View {
        let size = Tokens.RackGrid.dot
        let shown = Array(day.items.prefix(Params.rackDotsMax).enumerated())
        HStack(spacing: Tokens.RackGrid.dotGap) {
            ForEach(shown, id: \.offset) { entry in
                let item = entry.element
                let tint = Tokens.Tomato.mutedFill(state.tint(typeId: item.typeId))
                Group {
                    if item.kind == .voided {
                        Rectangle().strokeBorder(tint, lineWidth: Tokens.Shape.hairline)
                    } else {
                        Rectangle().fill(tint)
                    }
                }
                .frame(width: size, height: size)
            }
        }
        .frame(height: size)
    }
}
