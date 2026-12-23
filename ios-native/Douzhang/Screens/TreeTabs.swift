import SwiftUI

/// 樹頁的分頁列：一個標籤一顆（標籤色方塊、標籤名、點亮幾顆），最後一顆是「合」。
/// 寫標籤名不寫神名：兩個自訂標籤都是無名之神。標籤多了超過一排寬，就左右捲。
/// 有點得起的節點時右上一個金色小圓點：不是紅的、不閃。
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
            dot: Tokens.Colors.accent,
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

/// 一顆分頁。選著的是卡片底加主題色的框，其他是淡底。
struct TreeTab: View {
    var name: String
    var count: String
    var dot: Color
    var isHot: Bool
    var isOn: Bool
    var spoken: String
    var action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.TreePage.tabRadius)
        Button(action: action) {
            VStack(spacing: .zero) {
                RoundedRectangle(cornerRadius: Tokens.TribePage.chipDotRadius)
                    .fill(dot)
                    .frame(width: Tokens.TribePage.chipDot, height: Tokens.TribePage.chipDot)
                    .padding(.bottom, Tokens.TreePage.labelGap)
                Text(name)
                    .font(Tokens.Fonts.chipSmall)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Text(count)
                    .font(Tokens.Fonts.tab)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .lineLimit(1)
            .padding(.horizontal, Tokens.Layout.item)
            .frame(minWidth: Tokens.TreePage.tabWide, maxWidth: Tokens.TreePage.tabMost)
            .frame(minHeight: Tokens.TreePage.tabTall)
            .background(isOn ? Tokens.Colors.card : Tokens.Colors.fillButton, in: shape)
            .overlay {
                shape.strokeBorder(
                    isOn ? Tokens.Colors.accent : .clear,
                    lineWidth: Tokens.Shape.selectRing
                )
            }
            .overlay(alignment: .topTrailing) {
                if isHot {
                    Circle()
                        .fill(Tokens.TreePage.gold)
                        .frame(width: Tokens.TreePage.hotDot, height: Tokens.TreePage.hotDot)
                        .padding(Tokens.TreePage.hotInset)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
