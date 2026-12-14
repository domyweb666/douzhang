import SwiftUI

/// 番茄工作法頁最上面那張示意圖（12-15 多米選比較稿 B「番茄串」，做法照蒜日子的月曆樣式頁）：
/// 一排番茄，中間夾休息的膠囊，跟著選的那種休息與現在的設定換；右下一行灰字「範例」。只是樣子，點不到。
/// 畫什麼由 RhythmSample 算（數字就是真的會休的分鐘）；排不下（長休息每 5 顆、字級放大）換小一號那排。
struct RhythmPreview: View {
    var settings: AppSettings
    /// 範例裡一顆做幾分：現在選的標籤的長度
    var len: Double

    var body: some View {
        let steps = RhythmSample.steps(settings, len: len)
        VStack(alignment: .trailing, spacing: Tokens.Layout.tight) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                Text(Words.rhythmSampleHead(settings))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                ViewThatFits(in: .horizontal) {
                    chain(steps, compact: false)
                    chain(steps, compact: true)
                }
                .frame(maxWidth: .infinity, minHeight: Tokens.RhythmChain.chainHeight)
            }
            .padding(Tokens.Layout.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Tokens.Colors.card,
                in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
            )
            Text(Words.rhythmSampleCaption(settings.restMode, len: len))
                .font(Tokens.Fonts.tab)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .padding(.horizontal, Tokens.Layout.tight)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.rhythmSampleA11y(steps))
    }

    /// 一排：番茄、膠囊、番茄、膠囊……多的寬度平均分在中間。
    private func chain(_ steps: [RhythmStep], compact: Bool) -> some View {
        let shortest = steps.map(\.focus).min() ?? len
        return HStack(spacing: .zero) {
            ForEach(Array(steps.enumerated()), id: \.offset) { entry in
                if entry.offset > 0 {
                    Spacer(minLength: Tokens.RhythmChain.gap)
                }
                bean(entry.element, shortest: shortest, compact: compact)
                if entry.element.after != .end {
                    Spacer(minLength: Tokens.RhythmChain.gap)
                    pill(entry.element.after, compact: compact)
                }
            }
        }
    }

    /// 一顆番茄，下面寫做幾分。
    private func bean(_ step: RhythmStep, shortest: Double, compact: Bool) -> some View {
        let size = Tokens.RhythmChain.size(
            minutes: step.focus,
            shortest: shortest,
            compact: compact
        )
        return VStack(spacing: Tokens.Layout.tight) {
            TomatoView(color: .red, size: size)
            Text(Words.minutes(Int(step.focus)))
                .font(Tokens.Fonts.tab)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .fixedSize()
        }
    }

    /// 番茄後面那顆膠囊：短休息淡底、長休息主色底、不計時虛線框。
    @ViewBuilder
    private func pill(_ gap: RhythmGap, compact: Bool) -> some View {
        switch gap {
        case let .rest(minutes, long):
            Text(Words.rhythmSampleRest(minutes, long: long, compact: compact))
                .font(Tokens.Fonts.chipSmall)
                .foregroundStyle(long ? Tokens.Colors.onAccent : Tokens.Colors.accentText)
                .fixedSize()
                .padding(.vertical, Tokens.Space.xs)
                .padding(.horizontal, Tokens.Space.s)
                .background(long ? Tokens.Colors.accent : Tokens.Colors.soft, in: Capsule())
        case .open:
            HStack(spacing: Tokens.Space.xs) {
                Image(systemName: "play.fill")
                    .font(Tokens.Fonts.tab)
                if !compact {
                    Text(Words.rhythmSampleOpen)
                        .font(Tokens.Fonts.chipSmall)
                        .fixedSize()
                }
            }
            .foregroundStyle(Tokens.Colors.accentText)
            .padding(.vertical, Tokens.Space.xs)
            .padding(.horizontal, Tokens.Space.s)
            .overlay(
                Capsule().strokeBorder(
                    Tokens.Colors.accentText,
                    style: Tokens.RhythmChain.openStroke
                )
            )
        case .end:
            EmptyView()
        }
    }
}
