import SwiftUI

/// 分析裡的一個標籤：色塊、名字、占比的橫條，右邊換到幾份（有才寫）與多久。
/// 輔助使用的大字級一排放不下（名字會只剩「…」），改成名字、橫條、數字各自一排。
struct StatsTagRow: View {
    var tag: StatsTag
    var fill: Color
    /// 換到幾份；0 就不寫
    var amount: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                line
            }
        }
        .frame(minHeight: Tokens.Shape.buttonCompact)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var line: some View {
        HStack(spacing: Tokens.Space.s) {
            swatch
            label
                .lineLimit(1)
                .frame(width: Tokens.Rack.statsName, alignment: .leading)
            StatsShareBar(share: tag.share, fill: fill)
            VStack(alignment: .trailing, spacing: .zero) { numbers }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            HStack(spacing: Tokens.Space.s) {
                swatch
                label
            }
            StatsShareBar(share: tag.share, fill: fill)
            numbers
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Tokens.Space.s)
    }

    private var swatch: some View {
        PixelSwatch(color: fill, size: Tokens.PixelRack.tagSwatch)
    }

    private var label: some View {
        Text(name)
            .font(Tokens.Fonts.chip)
            .foregroundStyle(Tokens.Pixel.ink)
    }

    @ViewBuilder private var numbers: some View {
        if amount > 0 {
            Text(WordsPixelRack.tagGot(goods: goods, amount: amount))
                .font(Tokens.Fonts.chip)
                .foregroundStyle(Tokens.Pixel.ink)
        }
        Text(Words.duration(tag.minutes))
            .font(Tokens.Fonts.caption)
            .foregroundStyle(Tokens.Pixel.inkSub)
    }

    private var name: String {
        tag.removed ? Words.removedName(tag.type.name) : tag.type.name
    }

    private var goods: TribeGoods {
        TribeRule.goods(TribeRule.god(tag.type.id))
    }

    private var spoken: String {
        let time = Words.duration(tag.minutes)
        let tail = amount > 0 ? WordsPixelRack.gotTail(goods: goods, amount: amount) : ""
        return "\(name)，\(time)，\(Words.beansCount(tag.beans))" + tail
    }
}
