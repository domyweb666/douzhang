import SwiftUI

/// 說明卡「有多少、要多少」的一種物資：前面的色塊（那個標籤不在了就沒有）與字。
struct TreeCardOwned: Equatable {
    var color: TomatoColor?
    var text: String
}

/// 說明卡上的字：名字、是哪一欄的、一句用處、有多少要多少、那顆鈕。
struct TreeCardText: Equatable {
    var title: String
    /// 房子、技術、祭典、合；沒選任何一顆時是空的
    var kind = ""
    var line: String
    /// 「穀子 120／50」；只有現在可以點的才寫
    var have: String?
    /// 同一句拆成一種物資一項（畫面前面各畫一個色塊）；have 是 nil 時是空的
    var owned: [TreeCardOwned] = []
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
        let isOpen = TreeAsk.state(cell) == .open
        return TreeCardText(
            title: WordsTreeNodes.name(cell.node.branch, god: stock.god, row: cell.node.row),
            kind: WordsTree.column(cell.node.branch),
            line: use(cell, in: line),
            have: isOpen ? have : nil,
            owned: isOpen ? [TreeCardOwned(color: stock.color, text: have)] : [],
            ask: TreeAsk.make(cell, in: line)
        )
    }

    static func make(_ join: TreeJoinCell, in shot: TreeShot) -> TreeCardText {
        let owned = TreeFind.payers(shot, join).map { typeId -> TreeCardOwned in
            let stock = TreeFind.line(shot, typeId)?.stock
            let have = WordsTree.have(
                TribeRule.goods(TribeRule.god(typeId)),
                balance: stock?.balance ?? 0,
                cost: join.parts[typeId] ?? 0
            )
            return TreeCardOwned(color: stock?.color, text: have)
        }
        let isOpen = join.state == .open
        return TreeCardText(
            title: WordsTreeNodes.joinName(join.kind),
            kind: WordsTree.joinTab,
            line: WordsTreeNodes.joinLine(join.kind),
            have: isOpen ? WordsTree.joinHave(owned.map(\.text)) : nil,
            owned: isOpen ? owned : [],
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

/// 樹頁最下面的說明卡：亮階羊皮紙的面板（像素框），左右離螢幕邊跟土層上的鈕一樣遠。
/// 字多了卡片自己長高，格子讓位；最高到 most，再多就在卡片裡捲，鈕一定按得到。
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
                .padding(.horizontal, Tokens.Layout.cardPad)
                .padding(.vertical, Tokens.Layout.rowPadV)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    fitted = height
                }
                // 卡片裡可以捲：墊這個，鈕一碰就沉下去，不先等看是不是要捲
                .background(PromptTouches())
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: TreeCard.height(fitted: fitted, most: most))
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        .padding(.horizontal, Tokens.Pixel.deckSide)
        .padding(.bottom, Tokens.Layout.item)
    }

    /// 卡片多高：照內容，最矮 cardMin，最高 most。
    static func height(fitted: CGFloat, most: CGFloat) -> CGFloat {
        let least = Tokens.TreePage.cardMin
        return min(max(fitted, least), max(most, least))
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            HStack(spacing: Tokens.Layout.item) {
                Text(text.title)
                    .font(Tokens.Pixel.fontBig)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                if !text.kind.isEmpty {
                    kind
                }
                Spacer(minLength: .zero)
            }
            Text(text.line)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize(horizontal: false, vertical: true)
            if let have = text.have {
                // 兩種排成一排，放不下（字放大）就一種一行
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Tokens.Layout.cardPad) { owned }
                    VStack(alignment: .leading, spacing: Tokens.Layout.tight) { owned }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(have)
            }
            if let ask = text.ask {
                PixelButton(label: WordsTree.ask(ask), size: .mid, disabled: !ask.isActive) {
                    onAsk(ask)
                }
                // 字再放大，鈕會把卡片撐得太高
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
    }

    /// 名字旁邊的小標：房子、技術、祭典、合。暗階的紙當底。
    private var kind: some View {
        Text(text.kind)
            .font(Tokens.PixelTree.plateFont)
            .foregroundStyle(Tokens.Pixel.ink)
            .lineLimit(1)
            .padding(.horizontal, Tokens.PixelTree.kindPad)
            .frame(minHeight: Tokens.PixelTree.kindTall)
            .background(Tokens.Pixel.parchLo)
    }

    /// 有多少、要多少：一種物資一項，前面是標籤色的色塊。
    private var owned: some View {
        ForEach(text.owned.indices, id: \.self) { index in
            HStack(spacing: Tokens.Layout.tight) {
                if let color = text.owned[index].color {
                    PixelSwatch(
                        color: Tokens.Tomato.fill(color),
                        size: Tokens.PixelTree.purseSwatch
                    )
                }
                Text(text.owned[index].text)
                    .font(Tokens.Fonts.chipSmall)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Pixel.ink)
                    .lineLimit(1)
            }
        }
    }
}
