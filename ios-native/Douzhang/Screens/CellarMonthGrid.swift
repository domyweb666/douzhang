import SwiftUI

/// 整個月的格子：星期一排，下面一週一列。疊得多或有小圖的那一週整列一起長高，不會擠在一起。
struct DiaryMonthGrid: View {
    var weeks: [[DiaryMonthCell]]
    var state: AppState
    var onPick: (String) -> Void

    var body: some View {
        VStack(spacing: .zero) {
            HStack(spacing: .zero) {
                ForEach(Words.weekdayShort, id: \.self) { name in
                    Text(name)
                        .font(Tokens.Diary.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                        .frame(maxWidth: .infinity, minHeight: Tokens.Diary.gridNames)
                }
            }
            .accessibilityHidden(true)
            ForEach(weeks, id: \.first?.key) { week in
                HStack(alignment: .top, spacing: .zero) {
                    ForEach(week) { cell in
                        day(cell)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        // 七格一排：字再放大一格就放不下，到這一級為止
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, Tokens.Diary.gridSide)
        .padding(.top, Tokens.Diary.gridTop)
        .padding(.bottom, Tokens.Diary.gridBottom)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
    }

    /// 繩上有事的日子才是按鈕；沒有的只念日子（別月又沒有事的，讀屏略過）。
    @ViewBuilder
    private func day(_ cell: DiaryMonthCell) -> some View {
        let label = WordsDiary.monthCellSpoken(cell)
        if cell.hasKnots {
            Button {
                onPick(cell.key)
            } label: {
                DiaryMonthFace(cell: cell, state: state)
            }
            .buttonStyle(FadeStyle())
            .accessibilityLabel(label)
            .accessibilityHint(WordsDiary.monthDayHint)
        } else {
            DiaryMonthFace(cell: cell, state: state)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
                .accessibilityHidden(cell.isOutside)
        }
    }
}

/// 整個月的一格：日期、往上疊的色塊（只有作廢是一塊空心的）、那天蓋好的東西。今天一圈主色。
struct DiaryMonthFace: View {
    var cell: DiaryMonthCell
    var state: AppState

    var body: some View {
        VStack(spacing: Tokens.Diary.dayGap) {
            PixelDigits(text: String(DayKeys.dateOf(cell.key).map(dayNumber) ?? 1))
            VStack(spacing: Tokens.Diary.blockLap) {
                ForEach(Array(cell.blocks.enumerated()).reversed(), id: \.offset) { item in
                    block(Tokens.Tomato.fill(state.tint(typeId: item.element)))
                }
                if cell.isHollow {
                    block(Tokens.Pixel.parchHi)
                }
            }
            if cell.more > 0 {
                Text(WordsDiary.more(cell.more))
                    .font(Tokens.Diary.noteFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            if let mark = cell.mark {
                DiaryMark(raise: mark, state: state, cell: Tokens.Diary.markCell)
            }
        }
        .padding(.vertical, Tokens.Diary.dayPad)
        .frame(
            maxWidth: .infinity,
            minHeight: Tokens.Diary.dayTall,
            maxHeight: .infinity,
            alignment: .top
        )
        .background {
            if cell.isToday {
                Tokens.Pixel.parch
            }
        }
        .overlay {
            if cell.isToday {
                PixelFrameShape(unit: Tokens.Pixel.unitSmall)
                    .strokeBorder(Tokens.Pixel.main, lineWidth: Tokens.Pixel.unitSmall)
            }
        }
        .opacity(cell.isOutside ? Tokens.Diary.outside : 1)
        .contentShape(Rectangle())
    }

    private func block(_ fill: Color) -> some View {
        DiaryBlock(
            fill: fill,
            wide: Tokens.Diary.dayBlockWide,
            tall: Tokens.Diary.dayBlockTall
        )
    }

    private func dayNumber(_ date: Date) -> Int {
        Store.localCalendar().component(.day, from: date)
    }
}

/// 那天蓋好的那一棟：圖多大框就多大（PixelIcon 是固定的方塊，矮的房子上下會空一大截）。純裝飾。
struct DiaryMark: View {
    var raise: TribeRaise
    var state: AppState
    /// 一格幾點
    var cell: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sprite = PixelArt.thing(raise.god, tier: raise.tier)
        let color = Machine.typeOf(state, raise.typeId).color
        let inks = PixelInks.building(color, dark: colorScheme == .dark)
        let scale = displayScale
        let unit = max(1, Int((cell * scale).rounded()))
        let side = CGFloat(unit) / scale
        Canvas { context, _ in
            let spot = PixelSpot(x: 0, y: 0, unit: unit)
            PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: CGFloat(sprite.width) * side, height: CGFloat(sprite.height) * side)
        .accessibilityHidden(true)
    }
}
