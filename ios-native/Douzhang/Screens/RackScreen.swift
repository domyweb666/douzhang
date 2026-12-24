import SwiftUI

/// 番茄架看什麼：行事曆（月、週、3 天、天）或分析。
enum RackMode: Hashable {
    case calendar, stats
}

/// 點開看收據的那一天。
struct OpenDay: Identifiable {
    var id: String
}

/// 番茄架（左右滑三頁的左邊那頁）：時間帳本，12-13 照抄蒜日子的版面（比較稿主版＋X 左上選單）。
/// 最上面一列：左上選單圓鈕、大字月份、「今天」膠囊；選單裡換月／週／3 天／天，分隔線下面是分析。
/// 月檢視一週一週上下捲，點一天在那週下面展開當天面板；週、3 天、天是時間軸，換一段按標題列的 ‹ ›。
/// 這頁本身在左右滑的分頁裡：頁面裡不收左右滑，選單也只能按圓鈕打開。
/// 沒番茄的日子不寫 0、沒有連續數字。
struct RackScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(PagerMotion.self) private var pager
    @Environment(TribeBook.self) private var book: TribeBook?
    @State private var seen = RackSeen()
    @State private var mode = LaunchOptions.rackMode
    @State private var view = LaunchOptions.rackView
    @State private var range = StatsRange.week
    /// 時間軸與分析排的那段裡的一天；空的＝還沒選過，就是今天
    @State private var picked = LaunchOptions.rackPicked
    /// 月檢視展開面板的那天
    @State private var panelKey: String?
    @State private var openDay: OpenDay?
    @State private var menuOpen = LaunchOptions.rackMenu
    @State private var scroll = RackScroll(todayKey: Store.dayKey(TimeText.nowMillis()))

    private var selected: String {
        picked.isEmpty ? seen.todayKey : picked
    }

    /// 這頁看得到嗎：停在這頁，或三頁正在滑（滑一開始就換新，滑進來時已經是新的、不會空白或閃一下）。
    /// iOS 17 沒有「開始滑」的通知，滑過半才知道，所以一律當看得到（跟以前一樣每次都算）。
    private var inView: Bool {
        guard #available(iOS 18.0, *) else { return true }
        return pager.rest == nil || pager.rest == .rack
    }

    var body: some View {
        let shown = seen.refreshed(from: model, book: book, inView: inView)
        let isEmpty = !Receipt.hasAnyRecord(shown.state)
        VStack(alignment: .leading, spacing: .zero) {
            RackHeader(
                mode: mode,
                view: view,
                selected: selected,
                todayKey: seen.todayKey,
                scroll: scroll,
                onMenu: { menuOpen = true },
                onToday: goToday,
                onShift: shift
            )
            if isEmpty {
                empty.padding(.bottom, Tokens.Layout.bottomClear)
            } else if mode == .stats {
                stats
            } else {
                calendar
                    // 照蒜日子：字再放大，七欄一格只剩一個字，到這一級為止
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
        }
        // 整塊貼齊最上面：標題不能掉到畫面中間（空狀態自己會在剩下的空間置中）
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // 整頁鋪羊皮紙（介面改版 DD7）：跟首頁、設定同一種紙
        .background { PixelRackBack() }
        // 選單打開時，後面的不給讀屏念
        .accessibilityHidden(menuOpen)
        .overlay {
            RackSideMenu(isOpen: $menuOpen, mode: mode, view: view, onPick: pick)
                // 頁面本身留了左右邊距，選單要貼齊螢幕邊
                .padding(.horizontal, -Tokens.Space.screen)
        }
        // 滑到別頁就收起來，回來時不會還開著
        .onChange(of: pager.rest) { _, rest in
            if let rest, rest != .rack {
                menuOpen = false
            }
        }
        .sheet(item: $openDay) { day in
            DaySheet(dayKey: day.id, day: model.state.days[day.id])
        }
        .task { await openPanelForShot() }
    }

    /// 開發版截圖走查：月曆停好了再點開最近有收下的那一天，跟用手點同一條路。
    private func openPanelForShot() async {
        guard LaunchOptions.rackPanel else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 4))
        let kept = model.state.days.filter { !$0.value.beans.isEmpty }
        if let key = kept.keys.max() {
            toggle(key)
        }
    }

    /// 空狀態（系統的 ContentUnavailableView，字照舊）：
    /// 第一次是「第一顆響完…」＋回去開始一顆；剛清空是「全部清掉了…」＋去設定匯入。
    private var empty: some View {
        ContentUnavailableView {
            Text(seen.wiped ? Words.wipedLine : Words.rackEmpty)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Pixel.ink)
                .padding(.bottom, Tokens.Layout.group)
        } actions: {
            CompactButton(label: seen.wiped ? Words.wipedAction : Words.rackEmptyAction) {
                withAnimation(Tokens.Motion.transition) {
                    model.page = seen.wiped ? .settings : .home
                }
            }
        }
    }

    /// 行事曆那一半。換檢視是整塊淡出淡入（id 換了就當成另一塊），方塊不會滿場飛。
    @ViewBuilder private var calendar: some View {
        let state = seen.state
        Group {
            if view == .month {
                RackMonthView(
                    state: state,
                    todayKey: seen.todayKey,
                    got: seen.got,
                    openKey: panelKey,
                    scroll: scroll,
                    onToggle: toggle,
                    onOpenDay: { openDay = OpenDay(id: $0) }
                )
            } else {
                RackTimeGrid(
                    state: state,
                    view: view,
                    keys: RackCalendar.viewDays(view, selected: selected),
                    todayKey: seen.todayKey,
                    got: seen.got,
                    onPickDay: pickDay,
                    onOpen: { openDay = OpenDay(id: $0) }
                )
            }
        }
        .id(view)
        .transition(.opacity)
    }

    /// 分析那一半：先照舊顯示原本的分析（另一個分支在重做內容）。
    /// 換這週、這個月與 ‹ 這一段 › 放在第一張卡片下面。
    private var stats: some View {
        ScrollView {
            RackStatsPart(
                state: seen.state,
                got: seen.got,
                range: $range,
                selected: selected,
                todayKey: seen.todayKey,
                onShift: shift
            )
        }
        .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
        .scrollIndicators(.hidden)
        // 開發版截圖走查才會捲到最下面；正式 build 一律從上面開始
        .defaultScrollAnchor(LaunchOptions.statsEnd ? .bottom : nil)
    }

    /// 選單選了一種：換過去、收起選單。
    private func pick(_ next: RackMode, _ nextView: RackView) {
        if next != .calendar || nextView != .month {
            scroll.leave()
        }
        withAnimation(Tokens.Motion.transition) {
            mode = next
            view = nextView
            menuOpen = false
        }
    }

    /// 回到今天：月檢視捲到今天那週，時間軸排回今天那一段，分析回到這週或這個月。
    private func goToday() {
        if mode == .calendar, view == .month {
            scroll.jump(to: DayKeys.weekStart(seen.todayKey))
        } else {
            withAnimation(Tokens.Motion.change) { picked = "" }
        }
    }

    /// 換一段（時間軸用標題列的 ‹ ›，分析用卡片下面那排）。
    private func shift(_ step: Int) {
        let period = mode == .stats ? range.view : view
        withAnimation(Tokens.Motion.change) {
            picked = RackCalendar.shiftPeriod(period, selected: selected, step: step)
        }
    }

    /// 月檢視點一天：展開那天的面板，再點一次收起來；時間軸之後也排到這天。
    private func toggle(_ key: String) {
        withAnimation(Tokens.Motion.change) {
            if panelKey == key {
                panelKey = nil
            } else {
                panelKey = key
                picked = key
            }
        }
    }

    /// 3 天、週點上面的日期：切到那天的天檢視。
    private func pickDay(_ key: String) {
        withAnimation(Tokens.Motion.transition) {
            picked = key
            view = .day
        }
    }
}
