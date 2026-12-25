import SwiftUI

/// 番茄架左上選單的「分析」：照舊顯示原本的分析（StatsPanel 由另一個分支重做內容，這裡只負責放進來）。
/// 換這週、這個月的分段鈕與 ‹ 這一段 › 放在分析最上面（StatsPanel 的 footer）。
struct RackStatsPart: View {
    var state: AppState
    /// 每一趟換到幾份；nil 就不寫「換到」
    var got: PixelRackGot?
    @Binding var range: StatsRange
    var selected: String
    var todayKey: String
    var onShift: (Int) -> Void

    private let ranges = [
        SegmentOption(value: StatsRange.week, label: Words.viewWeek),
        SegmentOption(value: StatsRange.month, label: Words.viewMonth),
    ]

    var body: some View {
        StatsPanel(
            state: state, got: got, range: range,
            selected: selected, todayKey: todayKey, period: period
        ) {
            VStack(spacing: .zero) {
                Segmented(options: ranges, value: range) { range = $0 }
                    .frame(maxWidth: .infinity, alignment: .leading)
                periodNav
            }
        }
    }

    /// 卡片標題與那行事實開頭的那一段：這週、這個月，翻到以前就是那一段的名字。
    private var period: String {
        let isThisMonth = DayKeys.shiftMonth(selected, months: 0)
            == DayKeys.shiftMonth(todayKey, months: 0)
        return range == .month && isThisMonth ? Words.thisMonth : periodTitle
    }

    /// 這一段叫什麼：週＝這週或某月某日那週；月＝2026年11月；天＝11月17日 星期二。
    private var periodTitle: String {
        switch range {
        case .month:
            return Words.monthTitle(selected)
        case .week:
            let weekStart = DayKeys.weekStart(selected)
            let isThisWeek = weekStart == DayKeys.weekStart(todayKey)
            return isThisWeek ? Words.thisWeek : Words.weekOf(weekStart)
        case .day:
            return Words.dayTitle(selected)
        }
    }

    /// ‹ 這一段 ›。這一段已經包含今天就沒有 ›（不往還沒到的日子翻）。
    private var periodNav: some View {
        let atToday = RackCalendar.reachesToday(range.view, selected: selected, todayKey: todayKey)
        return HStack {
            PixelRackIconButton(kind: .back, a11yLabel: Words.prevPeriodA11y) { onShift(-1) }
            Text(periodTitle)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(maxWidth: .infinity)
            PixelRackIconButton(kind: .forth, a11yLabel: Words.nextPeriodA11y) { onShift(1) }
                .opacity(atToday ? 0 : 1)
                .disabled(atToday)
        }
        .padding(.top, Tokens.Layout.group)
    }
}
