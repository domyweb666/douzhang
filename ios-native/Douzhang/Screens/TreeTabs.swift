import SwiftUI

/// 樹頁的分頁列：一個標籤一顆（標籤色的色塊、標籤名、點陣數字的「點亮幾顆」），最後一顆是「合」。
/// 寫標籤名不寫神名：兩個自訂標籤都是無名之神。標籤多了超過一排寬，就左右捲。
/// 有點得起的節點時右上一個金色小方塊：不是紅的、不閃。
struct TreeTabs: View {
    var shot: TreeShot
    /// 現在看哪一頁；nil＝「合」
    var page: String?
    var onTurn: (String?) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Tokens.Layout.tight) {
                    ForEach(shot.lines) { line in
                        tab(line).id(String?.some(line.stock.id))
                    }
                    joinTab.id(String?.none)
                }
                .padding(.horizontal, Tokens.Layout.item)
                .background(PromptTouches())
            }
            // 開著時、換頁時把那一顆捲進來
            .onChange(of: page, initial: true) { _, next in
                proxy.scrollTo(next)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func tab(_ line: TreeLine) -> some View {
        let total = line.trunk.count + line.tech.count + line.rite.count
        return TreeTab(
            name: line.stock.tagName,
            count: WordsTree.count(lit: line.lit, of: total),
            dot: Tokens.Tomato.fill(line.stock.color),
            isHot: line.isHot,
            isOn: page == line.stock.id,
            spoken: WordsTree.tabSpoken(
                line.stock.tagName,
                lit: line.lit,
                of: total,
                isHot: line.isHot
            )
        ) {
            onTurn(line.stock.id)
        }
    }

    private var joinTab: some View {
        let done = shot.joins.filter { $0.state == .done }.count
        let hot = shot.joins.contains { TreeFind.canPay($0) }
        return TreeTab(
            name: WordsTree.joinTab,
            count: WordsTree.count(lit: done, of: shot.joins.count),
            isHot: hot,
            isOn: page == nil,
            spoken: WordsTree.tabSpoken(
                WordsTree.joinTab,
                lit: done,
                of: shot.joins.count,
                isHot: hot
            )
        ) {
            onTurn(nil)
        }
    }
}

/// 一顆分頁：像素框。選著的是亮階的紙、線粗一階、字粗一階；其他是暗階的紙、細線。
/// 「2/15」用點陣數字（一格 1 點，大字級 2 點）；count 要給半形斜線，點陣字形沒有全形的。
struct TreeTab: View {
    var name: String
    var count: String
    /// 標籤色的色塊；「合」沒有
    var dot: Color?
    var isHot: Bool
    var isOn: Bool
    var spoken: String
    var action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let cell = typeSize.isAccessibilitySize
            ? Tokens.Pixel.digitSmall : Tokens.PixelHome.digitTiny
        Button(action: action) {
            VStack(spacing: Tokens.Layout.tight) {
                HStack(spacing: Tokens.PixelTree.tabGap) {
                    if let dot {
                        PixelSwatch(color: dot, size: Tokens.PixelHome.stockSwatch)
                    }
                    Text(name)
                        .font(isOn ? Tokens.PixelTree.tabFontOn : Tokens.PixelTree.tabFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                }
                PixelDigits(text: count, cell: cell, color: Tokens.Pixel.inkSub)
                    .accessibilityHidden(true)
            }
            .lineLimit(1)
            .padding(.horizontal, Tokens.Layout.tight)
            // 大字級時內容比 tabTall 高，數字才不會貼到下面的線
            .padding(.vertical, Tokens.Layout.tight)
            .frame(minWidth: Tokens.TreePage.tabWide, maxWidth: Tokens.TreePage.tabMost)
            .frame(minHeight: Tokens.TreePage.tabTall)
            .pixelFrame(
                fill: isOn ? Tokens.Pixel.parchHi : Tokens.Pixel.parchLo,
                unit: isOn ? Tokens.Pixel.unit : Tokens.Pixel.unitSmall
            )
            .overlay(alignment: .topTrailing) {
                if isHot {
                    PixelSwatch(color: Tokens.Pixel.gold, size: Tokens.PixelTree.hotDot)
                        .padding(Tokens.Pixel.unit)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
