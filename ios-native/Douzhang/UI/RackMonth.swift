import SwiftUI

/// 番茄架的月檢視（照蒜日子 CalendarScreen 的 weekScroll 與 WeekBlock）：星期列，下面一週一週上下捲。
/// 有番茄的週攤成一張卡，一顆一個標籤色方塊；沒番茄的週收成一行，只剩日期與色點（多米 12-13 代決）。
/// 點一天，那週正下方展開當天面板；再點一次或按面板右上收合。點面板裡的一列開那天的收據。
/// 一打開停在今天那週；換月不用箭頭，上下捲就到。
struct RackMonthView: View {
    var state: AppState
    var todayKey: String
    /// 展開面板的那天；nil 是都沒展開
    var openKey: String?
    var scroll: RackScroll
    var onToggle: (String) -> Void
    var onOpenDay: (String) -> Void

    var body: some View {
        @Bindable var scroll = scroll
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
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $scroll.topWeek, anchor: .top)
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
            openKey: openKey,
            onToggle: onToggle,
            onOpenDay: onOpenDay
        )
        // 最下面看得到哪週：每一週自己回報露出來了沒（露一點點也算），只有變了才回報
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
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, Tokens.RackGrid.margin)
        .padding(.top, Tokens.Layout.item)
        .accessibilityHidden(true)
    }

    /// 剛進月曆時上面那些收成一行的週高度還沒量好，捲到今天那週會差半列（照蒜日子 settleFirstScroll）。
    /// 等排好再指定一次；位置要「有變」才會捲，所以先清掉再放回去。這段時間自己捲了就不拉回去。
    private func settle(_ proxy: ScrollViewProxy) async {
        let week = scroll.topWeek
        try? await Task.sleep(for: .milliseconds(Params.rackSettleMs))
        guard !Task.isCancelled, scroll.topWeek == week, let week else { return }
        proxy.scrollTo(week, anchor: .top)
        try? await Task.sleep(for: .milliseconds(Params.rackSettleGapMs))
        guard !Task.isCancelled, scroll.topWeek == week else { return }
        proxy.scrollTo(week, anchor: .top)
    }
}

/// 一週：攤開或收成一行；點開的那天在這週，下面多一塊當天面板。
struct RackWeekBlock: View {
    var week: RackWeek
    var state: AppState
    var todayKey: String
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
            .background(
                week.isOpen ? Tokens.Colors.card : .clear,
                in: RoundedRectangle(cornerRadius: Tokens.RackGrid.weekRadius)
            )
            .padding(.horizontal, Tokens.RackGrid.margin)
            if let openKey, let day = week.days.first(where: { $0.key == openKey }) {
                RackDayPanel(
                    day: day,
                    state: state,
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

/// 日期膠囊（照蒜日子 DayNumber）：今天主色實心圓，點開的那天主色框；過去的字淡一階。
/// 攤開的週 30 點、收起的週 26 點；每月 1 號寫「12/1」，字小一號。
struct RackDayNumber: View {
    var key: String
    var todayKey: String
    var isOpen: Bool
    var small: Bool

    var body: some View {
        let label = Words.rackCell(key)
        let isToday = key == todayKey
        let isLong = label.count > 2
        let side = small ? Tokens.RackGrid.dayCircleSmall : Tokens.RackGrid.dayCircle
        let font = small
            ? (isLong ? Tokens.Fonts.chipSmall : Tokens.Fonts.chip)
            : (isLong ? Tokens.Fonts.chip : Tokens.Fonts.bodyStrong)
        let ink = isToday
            ? Tokens.Colors.onAccent
            : (key < todayKey ? Tokens.Colors.textSecondary : Tokens.Colors.textPrimary)
        Text(label)
            .font(font)
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(Tokens.RackGrid.dayShrink)
            .padding(.horizontal, Tokens.RackGrid.gap)
            .frame(minWidth: side, minHeight: side)
            .background(Capsule().fill(isToday ? Tokens.Colors.accent : .clear))
            .overlay(
                Capsule().strokeBorder(
                    isOpen ? Tokens.Colors.accent : .clear,
                    lineWidth: Tokens.RackGrid.ring
                )
            )
    }
}

/// 攤開的週一格：一顆一個標籤色方塊寫標籤名，作廢是虛線框不填色；最多 5 個，再多寫「還有 N 顆」。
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
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.RackGrid.moreShrink)
            }
        }
        .padding(.horizontal, Tokens.Shape.hairline)
    }

    private func chip(_ item: TimelineItem) -> some View {
        let type = Machine.typeOf(state, item.typeId)
        let isVoid = item.kind == .voided
        let tint = Tokens.Tomato.block(type.color).color
        let shape = RoundedRectangle(cornerRadius: Tokens.RackGrid.chipRadius)
        return Text(type.name)
            .font(Tokens.Fonts.chipSmall)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(Tokens.RackGrid.chipShrink)
            .foregroundStyle(
                isVoid ? Tokens.Colors.textSecondary : Tokens.Tomato.onBody(type.color).color
            )
            .padding(.vertical, Tokens.RackGrid.chipPadV)
            .padding(.horizontal, Tokens.RackGrid.chipPadH)
            .frame(maxWidth: .infinity)
            .background {
                if isVoid {
                    shape.strokeBorder(tint, style: Tokens.RackGrid.voidStroke)
                } else {
                    shape.fill(tint)
                }
            }
    }
}

/// 收成一行的週一格：最多 4 個色點。番茄是標籤色實心，作廢是空心圈（收起的週不會有番茄，只會有作廢）。
struct RackDots: View {
    var day: RackDay
    var state: AppState

    var body: some View {
        let size = Tokens.RackGrid.dot
        let shown = Array(day.items.prefix(Params.rackDotsMax).enumerated())
        HStack(spacing: Tokens.RackGrid.dotGap) {
            ForEach(shown, id: \.offset) { entry in
                let item = entry.element
                let tint = Tokens.Tomato.body(Machine.typeOf(state, item.typeId).color).color
                Group {
                    if item.kind == .voided {
                        Circle().strokeBorder(tint, lineWidth: Tokens.Shape.hairline)
                    } else {
                        Circle().fill(tint)
                    }
                }
                .frame(width: size, height: size)
            }
        }
        .frame(height: size)
    }
}
