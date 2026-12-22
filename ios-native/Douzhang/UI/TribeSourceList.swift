import SwiftUI

/// 半頁「蓋到一半」「蓋好的」裡的一區：這一樣是哪幾顆番茄蓋的，新的在前。
/// 一列是日期、那顆在做什麼（沒填就是標籤名）、用了幾份；最多列 TribeRule.sourceShown 顆，
/// 列不完的最下面一行講還有幾顆。一顆都對不到就整區不畫。
struct TribeSourceList: View {
    var sources: [TribeSource]
    var tagName: String
    @ScaledMetric(relativeTo: .footnote) private var dateWidth = Tokens.TribePage.dateColumn

    var body: some View {
        if !sources.isEmpty {
            let shown = Array(sources.prefix(TribeRule.sourceShown))
            let more = sources.count - shown.count
            VStack(alignment: .leading, spacing: .zero) {
                Text(WordsTribeUI.sourcesTitle)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .padding(.bottom, Tokens.Layout.tight)
                    .accessibilityAddTraits(.isHeader)
                ForEach(shown) { source in
                    row(source)
                }
                if more >= 1 {
                    Text(WordsTribeUI.sourcesMore(more))
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .padding(.top, Tokens.Layout.tight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ source: TribeSource) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
            Text(WordsTribeUI.historyDay(source.time))
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: dateWidth, alignment: .leading)
            Text(WordsTribeUI.sourceDoing(source, tagName: tagName))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(WordsTribeUI.sourceAmount(source.amount))
                .font(Tokens.Fonts.sub)
                .monospacedDigit()
                .foregroundStyle(Tokens.Colors.textSecondary)
                .lineLimit(1)
        }
        .padding(.vertical, Tokens.Layout.rowPadV)
        .overlay(alignment: .top) {
            Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsTribeUI.sourceSpoken(source, tagName: tagName))
    }
}
