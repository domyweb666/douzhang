import Observation
import SwiftUI

/// 月檢視捲到哪：最上面與最下面看得到的那週（每週自己回報露出來了沒）。
/// 標題寫哪個月、「今天」鈕出不出現看這個（照蒜日子 CalendarViewModel 的 topWeekID、bottomWeekID）。
/// 標題列自己讀它：捲動時只重算標題列，月曆本身不跟著重算。
@MainActor
@Observable
final class RackScroll {
    private(set) var topWeek: String?
    private(set) var bottomWeek: String?
    /// 每按一次「今天」就加一，月曆收到就捲到 target 那週
    private(set) var jumps = 0
    private(set) var target = ""
    /// 現在看得到的週。只用來算 topWeek、bottomWeek，畫面不直接看
    @ObservationIgnored private var shown: Set<String> = []
    @ObservationIgnored private var settled = false
    /// 月曆停好了、還在畫面上：這時回報的才拿來記最上面那週
    @ObservationIgnored private var isFollowing = false
    /// 週一往後幾天是週日
    private static let toSunday = 6

    init(todayKey: String) {
        topWeek = DayKeys.weekStart(todayKey)
    }

    /// 一週捲進或捲出畫面。最上面、最下面那週有變才更新，標題不用每捲一點就重算。
    func visibility(_ week: String, isShown: Bool) {
        if isShown {
            shown.insert(week)
        } else {
            shown.remove(week)
        }
        let bottom = shown.max()
        if bottom != bottomWeek {
            bottomWeek = bottom
        }
        recordTop()
    }

    /// 月曆停好了：從現在起跟著記最上面那週。
    func follow() {
        isFollowing = true
        recordTop()
    }

    /// 要換到別的檢視：月曆拆掉時各週會一個一個回報不見，那些不算，回來才停得回原本那週。
    func leave() {
        isFollowing = false
    }

    private func recordTop() {
        guard isFollowing, let top = shown.min(), top != topWeek else { return }
        topWeek = top
    }

    /// 月曆出現時要對齊哪一週：第一次是今天那週，
    /// 之後換檢視再回來是上次捲到的那週。
    func settleTarget(todayKey: String) -> String? {
        isFollowing = false
        guard settled else {
            settled = true
            return DayKeys.weekStart(todayKey)
        }
        return topWeek
    }

    func jump(to week: String) {
        target = week
        topWeek = week
        jumps += 1
    }

    /// 畫面上看得到的第一天與最後一天：最上面那週的週一到最下面那週的週日。
    /// 還沒有週回報（或回報的還是跳過來之前的週）時只算最上面那一週。
    func shownDays(todayKey: String) -> (first: String, last: String) {
        let top = topWeek ?? DayKeys.weekStart(todayKey)
        let bottom = bottomWeek.flatMap { $0 >= top ? $0 : nil } ?? top
        return (top, DayKeys.shift(bottom, days: Self.toSunday))
    }
}

/// 番茄架最上面那一列（照蒜日子 CalendarScreen 的 header）：左上選單鈕、大字月份＋小的年份，
/// 右邊「今天」牌子（今天不在畫面上才出現，位置一直留著）。週、3 天、天的「今天」兩邊多 ‹ ›，換上一段、下一段。
/// 分析沒有月份，大字寫「分析」。
/// 介面改版 DD7：圓鈕、膠囊換成像素框與小圖示，年份換點陣數字；排法、讀屏的字照舊。
struct RackHeader: View {
    var mode: RackMode
    var view: RackView
    /// 時間軸排的那段裡的一天
    var selected: String
    var todayKey: String
    var scroll: RackScroll
    var onMenu: () -> Void
    var onToday: () -> Void
    var onShift: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isMonth: Bool {
        view == .month
    }

    var body: some View {
        HStack(spacing: Tokens.Layout.item) {
            PixelRackIconButton(kind: .menu, a11yLabel: Words.rackMenuA11y, framed: true) {
                onMenu()
            }
            if mode == .stats {
                Text(Words.rackModeStats)
                    .font(Tokens.Fonts.largeTitle)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: .zero)
            } else {
                let span = shownSpan
                title(RackWeeks.titleKey(todayKey, first: span.first, last: span.last))
                Spacer(minLength: .zero)
                // 右邊這幾顆不縮：字放到最大會把整頁撐得比螢幕寬、左邊被切掉
                trailing(RackWeeks.place(todayKey, first: span.first, last: span.last))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
        }
        .frame(minHeight: Tokens.RackHead.button)
        .padding(.top, Tokens.Layout.item)
    }

    /// 畫面上看得到的日子：月曆是捲到的那幾週，時間軸是排的那幾天。
    private var shownSpan: (first: String, last: String) {
        if isMonth {
            return scroll.shownDays(todayKey: todayKey)
        }
        let days = RackCalendar.viewDays(view, selected: selected)
        return (days.first ?? selected, days.last ?? selected)
    }

    /// 捲到別的月份時數字用翻的，不直接跳。時間軸寫排的那幾天中間那天的月份。
    private func title(_ key: String) -> some View {
        let shown = isMonth ? key : midDay
        let month = Words.rackMonth(shown)
        return HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.tight) {
            Text(month)
                .font(Tokens.Fonts.largeTitle)
                .foregroundStyle(Tokens.Pixel.ink)
                .contentTransition(.numericText())
            // 字很大時時間軸右邊有三顆鈕，年份讓給月份，月份才不會只剩「…」；讀屏照樣念年份
            if isMonth || !typeSize.isAccessibilitySize {
                PixelDigits(text: Words.rackYear(shown), color: Tokens.Pixel.inkSub)
            }
        }
        .animation(Tokens.Motion.change, value: month)
        .lineLimit(1)
        .minimumScaleFactor(Tokens.RackHead.shrink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.rackTitleA11y(shown))
        .accessibilityAddTraits(.isHeader)
    }

    private var midDay: String {
        let days = RackCalendar.viewDays(view, selected: selected)
        return days.isEmpty ? selected : days[days.count / 2]
    }

    /// 月檢視只有「今天」；時間軸是 ‹ 今天 ›。畫面上已經有今天就沒有 ›（不往還沒到的日子翻）。
    @ViewBuilder private func trailing(_ place: TodayPlace) -> some View {
        if isMonth {
            todayPill(place)
        } else {
            let atToday = RackCalendar.reachesToday(view, selected: selected, todayKey: todayKey)
            HStack(spacing: Tokens.Layout.tight) {
                PixelRackIconButton(kind: .back, a11yLabel: Words.prevPeriodA11y) {
                    onShift(-1)
                }
                todayPill(place)
                PixelRackIconButton(kind: .forth, a11yLabel: Words.nextPeriodA11y) {
                    onShift(1)
                }
                .opacity(atToday ? 0 : 1)
                .disabled(atToday)
                .accessibilityHidden(atToday)
            }
        }
    }

    private func todayPill(_ place: TodayPlace) -> some View {
        let isHidden = place == .shown
        return Button(action: onToday) {
            Text(Words.rackTodayLabel(place, vertical: isMonth))
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, Tokens.Layout.group)
                .frame(minHeight: Tokens.Shape.tapMin)
                .background(PixelFrame(fill: Tokens.Pixel.parchHi))
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.rackTodayA11y(place, vertical: isMonth))
        .opacity(isHidden ? 0 : 1)
        .allowsHitTesting(!isHidden)
        .accessibilityHidden(isHidden)
        .animation(Tokens.Motion.change, value: isHidden)
    }
}

/// 白底圓鈕、主色圖示（照蒜日子 CircleIconButton）：原本的左上選單、時間軸的 ‹ ›。
/// 介面改版 DD7 之後沒有人掛（換成 PixelRackIconButton），先留著不刪。
struct RackRoundButton: View {
    var systemName: String
    var a11yLabel: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.accentText)
                .frame(width: Tokens.RackHead.button, height: Tokens.RackHead.button)
                .background(Tokens.Colors.card, in: Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(a11yLabel)
    }
}
