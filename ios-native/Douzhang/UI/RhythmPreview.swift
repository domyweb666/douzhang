import SwiftUI

/// 專注節奏頁最上面那張示意圖（12-15 多米選比較稿 B，做法照蒜日子的月曆樣式頁）：
/// 一排色塊（一趟一塊），中間夾休息的小像素框，跟著選的那種休息與現在的設定換；右下一行小字「範例」。
/// 只是樣子，點不到。介面改版 DD6：白卡換面板、旗子換色塊、膠囊換小像素框，「範例」那行收進面板裡。
/// 畫什麼由 RhythmSample 算（數字就是真的會休的分鐘）；排不下（長休息每 5 趟、字級放大）換小一號那排。
struct RhythmPreview: View {
    var settings: AppSettings
    /// 範例裡一趟做幾分：現在選的標籤的長度
    var len: Double

    var body: some View {
        let steps = RhythmSample.steps(settings, len: len)
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            Text(Words.rhythmSampleHead(settings))
                .font(Tokens.PixelSettings.capFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
            ViewThatFits(in: .horizontal) {
                chain(steps, compact: false)
                chain(steps, compact: true)
            }
            .frame(maxWidth: .infinity, minHeight: Tokens.RhythmChain.chainHeight)
            Text(Words.rhythmSampleCaption(settings.restMode, len: len))
                .font(Tokens.Fonts.tab)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(Tokens.Layout.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.rhythmSampleA11y(steps))
    }

    /// 一排：色塊、小框、色塊、小框……多的寬度平均分在中間。
    private func chain(_ steps: [RhythmStep], compact: Bool) -> some View {
        let shortest = steps.map(\.focus).min() ?? len
        return HStack(spacing: .zero) {
            ForEach(Array(steps.enumerated()), id: \.offset) { entry in
                if entry.offset > 0 {
                    Spacer(minLength: Tokens.RhythmChain.gap)
                }
                block(entry.element, shortest: shortest, compact: compact)
                if entry.element.after != .end {
                    Spacer(minLength: Tokens.RhythmChain.gap)
                    pill(entry.element.after, compact: compact)
                }
            }
        }
    }

    /// 一趟：一個色塊（做越久越大），下面寫做幾分。
    private func block(_ step: RhythmStep, shortest: Double, compact: Bool) -> some View {
        let side = Tokens.PixelSettings.stepSide(
            minutes: step.focus,
            shortest: shortest,
            compact: compact
        )
        return VStack(spacing: Tokens.Layout.tight) {
            PixelSwatch(color: Tokens.Tomato.pod, size: side, edge: Tokens.Pixel.unit)
            Text(Words.minutes(Int(step.focus)))
                .font(Tokens.Fonts.tab)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize()
        }
    }

    /// 色塊後面那個小框：短休息暗階的紙、長休息主題色、不計時亮階的紙加一個往前的箭頭。
    @ViewBuilder
    private func pill(_ gap: RhythmGap, compact: Bool) -> some View {
        switch gap {
        case let .rest(minutes, long):
            Text(Words.rhythmSampleRest(minutes, long: long, compact: compact))
                .font(Tokens.Fonts.chipSmall)
                .foregroundStyle(long ? Tokens.Pixel.onMain : Tokens.Pixel.ink)
                .fixedSize()
                .padding(.horizontal, Tokens.PixelSettings.restPad)
                .frame(minHeight: Tokens.PixelSettings.restTall)
                .pixelFrame(
                    fill: long ? Tokens.Pixel.main : Tokens.Pixel.parchLo,
                    unit: Tokens.Pixel.unitSmall
                )
        case .open:
            HStack(spacing: Tokens.Space.xs) {
                PixelGlyphView(kind: .forward, size: Tokens.PixelSettings.glyph)
                if !compact {
                    Text(Words.rhythmSampleOpen)
                        .font(Tokens.Fonts.chipSmall)
                        .fixedSize()
                }
            }
            .foregroundStyle(Tokens.Pixel.ink)
            .padding(.horizontal, Tokens.PixelSettings.restPad)
            .frame(minHeight: Tokens.PixelSettings.restTall)
            .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
        case .end:
            EmptyView()
        }
    }
}
