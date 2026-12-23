import SwiftUI

/// 說明卡上的字：名字、是哪一欄的、一句用處、有多少要多少、那顆鈕。
struct TreeCardText: Equatable {
    var title: String
    /// 房子、技術、祭典、合；沒選任何一顆時是空的
    var kind = ""
    var line: String
    /// 「穀子 120／50」；只有現在可以點的才寫
    var have: String?
    var ask: TreeAsk?

    static let empty = TreeCardText(title: WordsTree.emptyTitle, line: WordsTree.emptyBody)

    /// 選著的那一顆要寫什麼。沒選、那一顆不在了（標籤被刪）都是那句「點一顆看看」。
    static func make(_ shot: TreeShot, picked: TreeKey?) -> TreeCardText {
        guard let picked else { return empty }
        switch picked {
        case let .node(node):
            guard let line = TreeFind.line(shot, node.typeId),
                  let cell = TreeFind.cell(shot, node) else { return empty }
            return make(cell, in: line)
        case let .join(kind):
            return TreeFind.join(shot, kind).map { make($0, in: shot) } ?? empty
        }
    }

    static func make(_ cell: TreeCell, in line: TreeLine) -> TreeCardText {
        let stock = line.stock
        let have = WordsTree.have(stock.goods, balance: stock.balance, cost: cell.cost)
        return TreeCardText(
            title: WordsTreeNodes.name(cell.node.branch, god: stock.god, row: cell.node.row),
            kind: WordsTree.column(cell.node.branch),
            line: use(cell, in: line),
            have: TreeAsk.state(cell) == .open ? have : nil,
            ask: TreeAsk.make(cell, in: line)
        )
    }

    static func make(_ join: TreeJoinCell, in shot: TreeShot) -> TreeCardText {
        let have = TreeFind.payers(shot, join).map { typeId in
            WordsTree.have(
                TribeRule.goods(TribeRule.god(typeId)),
                balance: TreeFind.line(shot, typeId)?.stock.balance ?? 0,
                cost: join.parts[typeId] ?? 0
            )
        }
        return TreeCardText(
            title: WordsTreeNodes.joinName(join.kind),
            kind: WordsTree.joinTab,
            line: WordsTreeNodes.joinLine(join.kind),
            have: join.state == .open ? WordsTree.joinHave(have) : nil,
            ask: TreeAsk.make(join)
        )
    }

    /// 那一句用處。房子寫它開出什麼；技術、祭典照規則給的效果寫。
    static func use(_ cell: TreeCell, in line: TreeLine) -> String {
        let god = line.stock.god
        let tag = line.stock.tagName
        switch cell.node.branch {
        case .learn:
            return house(cell, in: line)
        case .tech:
            return cell.perk.map { WordsTreeNodes.perk($0, god: god, tagName: tag) } ?? ""
        case .rite:
            return cell.show.map { WordsTreeNodes.show($0, god: god) } ?? ""
        }
    }

    private static func house(_ cell: TreeCell, in line: TreeLine) -> String {
        let row = cell.node.row
        let opens = WordsTreeNodes.opened(line.stock.god, row: row)
        switch TreeAsk.state(cell) {
        case .built:
            return WordsTree.houseOpened(opens)
        case .site:
            return WordsTree.houseRising(opens)
        default:
            guard line.buildCosts.indices.contains(row) else { return WordsTree.houseRising(opens) }
            return WordsTree.houseAhead(opens, cost: line.buildCosts[row], goods: line.stock.goods)
        }
    }

    /// 點亮之後最上面那句話。
    static func litLine(_ shot: TreeShot, key: TreeKey) -> String {
        switch key {
        case let .join(kind):
            let effect = WordsTreeNodes.joinLine(kind)
            return WordsTree.lit(WordsTreeNodes.joinName(kind), effect: effect)
        case let .node(node):
            let name = WordsTreeNodes.name(node)
            guard node.branch != .learn else { return WordsTree.learnedHouse(name) }
            let line = TreeFind.line(shot, node.typeId)
            let cell = TreeFind.cell(shot, node)
            guard let line, let cell else { return WordsTree.lit(name, effect: "") }
            return WordsTree.lit(name, effect: use(cell, in: line))
        }
    }
}

/// 樹頁最下面的說明卡。字多了卡片自己長高，格子讓位；最高到 most，再多就在卡片裡捲，鈕一定按得到。
struct TreeCard: View {
    var text: TreeCardText
    /// 最高多高
    var most: CGFloat
    var onAsk: (TreeAsk) -> Void
    @State private var fitted = Tokens.TreePage.cardMin

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.top, Tokens.Layout.cardPad)
                .padding(.bottom, Tokens.Layout.item)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    fitted = height
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: TreeCard.height(fitted: fitted, most: most))
        .background {
            UnevenRoundedRectangle(
                topLeadingRadius: Tokens.Shape.radiusCard,
                topTrailingRadius: Tokens.Shape.radiusCard
            )
            .fill(Tokens.Colors.card)
            .ignoresSafeArea(edges: .bottom)
        }
    }

    /// 卡片多高：照內容，最矮 cardMin，最高 most。
    static func height(fitted: CGFloat, most: CGFloat) -> CGFloat {
        let least = Tokens.TreePage.cardMin
        return min(max(fitted, least), max(most, least))
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
                Text(text.title)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: .zero)
                Text(text.kind)
                    .font(Tokens.Fonts.tab)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            Text(text.line)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let have = text.have {
                Text(have)
                    .font(Tokens.Fonts.chipSmall)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            if let ask = text.ask {
                BigButton(label: WordsTree.ask(ask), disabled: !ask.isActive) { onAsk(ask) }
                    // 字再放大，鈕的高度放不下
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
    }
}
