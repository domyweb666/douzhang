import SwiftUI
import UIKit

/// 日記的「整個月」（GG5，稿子 A-month）：一次一個月，‹ › 換月，「回這一週」回到繩子。
/// 格子疊色塊（一趟一塊）加那天蓋好的東西的小圖；下面「這個月」只寫事實，不跟上個月比。
/// 點一天回到繩子的那一天；繩上沒有事的日子點不了。
struct CellarMonth: View {
    /// 紀錄與每一趟換到幾份（CellarDiary 已經換新過的那一份）
    var shown: RackSeen
    /// 排好的繩（DiaryRope.days）
    var days: [DiaryDay]
    /// 正在看的那個月，那個月的哪一天都可以
    var month: String
    var isTribeOn: Bool
    var onMonth: (String) -> Void
    var onBack: () -> Void
    var onPick: (String) -> Void

    var body: some View {
        let atToday = RackCalendar.reachesToday(
            .month, selected: month, todayKey: shown.todayKey
        )
        ScrollView {
            VStack(spacing: Tokens.Diary.panelGap) {
                DiaryMonthHead(
                    month: month,
                    todayKey: shown.todayKey,
                    atToday: atToday,
                    onShift: shift,
                    onBack: onBack
                )
                .modifier(StrataLate(row: 1))
                .modifier(StrataRoomFade())
                DiaryMonthGrid(
                    weeks: DiaryMonth.weeks(days, month: month, todayKey: shown.todayKey),
                    state: shown.state,
                    onPick: onPick
                )
                .modifier(StrataLate(row: 2))
                DiaryMonthFacts(
                    title: WordsDiary.monthSumTitle(month, isNow: atToday),
                    sum: DiaryMonth.sum(shown.state, days: days, month: month),
                    got: got,
                    state: shown.state,
                    isTribeOn: isTribeOn
                )
                .modifier(StrataLate(row: 3))
            }
            .padding(.horizontal, Tokens.Cellar.side)
            .background(PromptTouches())
        }
        .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
        .scrollIndicators(.hidden)
        // 兩指 Z 字先回繩子，不是直接回地面
        .accessibilityAction(.escape, onBack)
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: WordsDiary.wholeMonth)
        }
    }

    /// 這個月換到幾份；部落關掉、對不上帳是 nil
    private var got: Int? {
        guard isTribeOn else { return nil }
        return shown.got?.total(Stats.rangeDays(.month, selected: month))
    }

    private func shift(_ step: Int) {
        withAnimation(Tokens.Motion.change) {
            onMonth(DayKeys.shiftMonth(month, months: step))
        }
    }
}

/// 最上面那一排，寫在土色上：‹ 12月 ›，右邊「回這一週」。不是今年就多寫是哪一年。
struct DiaryMonthHead: View {
    var month: String
    var todayKey: String
    var atToday: Bool
    var onShift: (Int) -> Void
    var onBack: () -> Void

    var body: some View {
        HStack(spacing: .zero) {
            arrow(.back, label: WordsDiary.prevMonth) { onShift(-1) }
            title
            arrow(.forth, label: WordsDiary.nextMonth) { onShift(1) }
                .opacity(atToday ? Tokens.Diary.arrowOff : 1)
                .disabled(atToday)
            Spacer(minLength: Tokens.Diary.rowGap)
            DiaryHop(action: onBack) {
                PixelRackGlyph(kind: .back)
                    .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                Text(WordsDiary.backToWeek)
            }
            .fixedSize()
        }
        // 這一排不換行：字放到最大會比螢幕寬，到這一級為止（跟上面那一排牌子一樣）
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var title: some View {
        HStack(alignment: .lastTextBaseline, spacing: Tokens.Diary.monthGap) {
            PixelDigits(
                text: WordsDiary.monthDigits(month),
                cell: Tokens.Pixel.digitMid,
                color: Tokens.Diary.onSoil
            )
            Text(WordsDiary.monthUnit)
                .font(Tokens.Diary.monthFont)
            if Words.rackYear(month) != Words.rackYear(todayKey) {
                Text(Words.rackYear(month))
                    .font(Tokens.Diary.noteFont)
            }
        }
        .foregroundStyle(Tokens.Diary.onSoil)
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.rackTitleA11y(month))
        .accessibilityAddTraits(.isHeader)
    }

    private func arrow(
        _ kind: PixelRackGlyph.Kind,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            PixelRackGlyph(kind: kind)
                .fill(Tokens.Diary.onSoil)
                .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                .frame(width: Tokens.Shape.tapMin, height: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(label)
    }
}

/// 「這個月」那一段：專注、收下、換到；蓋好、學會、貼紙；下面是色塊與小圖的圖例。
struct DiaryMonthFacts: View {
    var title: String
    var sum: DiaryMonthSum
    var got: Int?
    var state: AppState
    var isTribeOn: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: Tokens.Diary.sumTop) {
                Text(title)
                    .font(Tokens.Diary.titleFont)
                    .accessibilityAddTraits(.isHeader)
                line(WordsDiary.monthFocus(sum, got: got))
                line(WordsDiary.monthTribe(sum))
                if !sum.tags.isEmpty || house != nil {
                    legend
                        .padding(.top, Tokens.Diary.legendTop)
                }
            }
            .foregroundStyle(Tokens.Pixel.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Tokens.Diary.sumPad)
        }
    }

    @ViewBuilder
    private func line(_ text: String?) -> some View {
        if let text {
            Text(text)
                .font(Tokens.Diary.sumFont)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 圖例裡的小圖用這個月最後蓋好的那一棟
    private var house: TribeRaise? {
        sum.built.last { $0.craft == nil }
    }

    /// 一項一項由左到右排；字放很大時一項一行，長的標籤名才能換行
    @ViewBuilder private var legend: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Tokens.Diary.legendInner) { items }
        } else {
            FlowRow(spacing: Tokens.Diary.legendGap) { items }
        }
    }

    @ViewBuilder private var items: some View {
        ForEach(sum.tags, id: \.id) { tag in
            item(WordsDiary.legend(tag: tag.name, goods: goods(tag))) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(state.tint(of: tag)),
                    size: Tokens.Diary.legendSwatch
                )
            }
        }
        if let house {
            item(WordsDiary.monthMark) {
                DiaryMark(raise: house, state: state, cell: Tokens.Diary.markCellSmall)
            }
        }
    }

    private func goods(_ tag: TagType) -> TribeGoods? {
        isTribeOn ? TribeRule.goods(TribeRule.god(tag.id)) : nil
    }

    private func item(_ text: String, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: Tokens.Diary.legendInner) {
            icon()
            Text(text)
                .font(Tokens.Diary.noteFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
        .accessibilityElement(children: .combine)
    }
}
