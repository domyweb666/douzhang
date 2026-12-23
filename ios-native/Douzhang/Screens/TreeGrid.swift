import SwiftUI

/// 一條線的格子：3 欄 5 排，左邊技術、中間五棟房子（由上往下）、右邊祭典，後面是連線。
/// 平常剛好放滿、不捲；手機太矮或字放大到放不下時才可以上下捲，節點不會疊在一起。
/// 讀屏一排一排念，每排先房子、再技術、祭典；連線略過。
struct TreeGrid: View {
    var line: TreeLine
    var picked: TreeKey?
    var onPick: (TreeKey) -> Void
    @ScaledMetric(relativeTo: .caption) private var labels = Tokens.TreePage.labels
    @ScaledMetric(relativeTo: .caption) private var head = Tokens.TreePage.head

    var body: some View {
        GeometryReader { proxy in
            let count = line.trunk.count
            let room = proxy.size.height - head
            let tall = TreeGrid.rowHeight(room: room, rows: count, labels: labels)
            ScrollView {
                VStack(spacing: .zero) {
                    heads
                    VStack(spacing: .zero) {
                        ForEach(line.trunk.indices, id: \.self) { index in
                            row(index).frame(height: tall, alignment: .top)
                        }
                    }
                    .background(alignment: .top) {
                        TreeRopes(line: line, tall: tall)
                            .frame(height: tall * CGFloat(count))
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// 一排多高：平分剩下的高度，但不能矮到方塊加兩行字放不下。
    static func rowHeight(room: CGFloat, rows: Int, labels: CGFloat) -> CGFloat {
        let least = Tokens.TreePage.rowPad + Tokens.TreePage.node + labels
        return max(least, room / CGFloat(max(1, rows)))
    }

    private var heads: some View {
        HStack(spacing: .zero) {
            ForEach([TreeBranch.tech, .learn, .rite], id: \.self) { branch in
                Text(WordsTree.column(branch))
                    .font(Tokens.Fonts.tab)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: head)
        .accessibilityHidden(true)
    }

    private func row(_ index: Int) -> some View {
        HStack(alignment: .top, spacing: .zero) {
            node(line.tech, index).accessibilitySortPriority(1)
            node(line.trunk, index).accessibilitySortPriority(2)
            node(line.rite, index)
        }
        .padding(.top, Tokens.TreePage.rowPad)
        .accessibilityElement(children: .contain)
    }

    /// 那一欄沒有這一排就留一格空的，三欄才對得齊。
    @ViewBuilder
    private func node(_ cells: [TreeCell], _ row: Int) -> some View {
        if cells.indices.contains(row) {
            let cell = cells[row]
            TreeNodeView(look: TreeGrid.look(cell, in: line, picked: picked)) {
                onPick(.node(cell.node))
            }
        } else {
            Color.clear.frame(maxWidth: .infinity)
        }
    }

    // MARK: 一顆畫成什麼樣

    static func look(_ cell: TreeCell, in line: TreeLine, picked: TreeKey?) -> TreeNodeLook {
        let stock = line.stock
        let state = TreeAsk.state(cell)
        let name = WordsTreeNodes.name(cell.node.branch, god: stock.god, row: cell.node.row)
        let small = under(cell, state: state)
        let home = TreeHouse(god: stock.god, tier: cell.node.row + 1, color: stock.color)
        return TreeNodeLook(
            name: name,
            under: small,
            state: state,
            house: cell.node.branch == .learn ? home : nil,
            color: stock.color,
            isFar: cell.isFar,
            canPay: state == .open && cell.need <= 0,
            isPicked: picked == .node(cell.node),
            spoken: WordsTree.nodeSpoken(
                name,
                column: WordsTree.column(cell.node.branch),
                state: state,
                under: small,
                have: state == .open ? WordsTree.haveSpoken(stock) : nil
            )
        )
    }

    /// 名字下面那行小字。
    static func under(_ cell: TreeCell, state: TreeState) -> String {
        switch state {
        case .locked, .open: WordsTree.cost(cell.cost)
        case .learned: WordsTree.canBuild
        case .site: WordsTree.rising(cell.share ?? 0)
        case .built: WordsTree.built
        case .done: WordsTree.learned
        }
    }
}

/// 「合」那一頁：三顆排在中間一欄，沒有連線。兩種物資各付一半，小字寫各要幾份。
struct TreeJoinGrid: View {
    var shot: TreeShot
    var picked: TreeKey?
    var onPick: (TreeKey) -> Void
    @ScaledMetric(relativeTo: .caption) private var labels = Tokens.TreePage.labels

    var body: some View {
        GeometryReader { proxy in
            let tall = TreeGrid.rowHeight(
                room: proxy.size.height,
                rows: Tokens.TreePage.rows,
                labels: labels
            )
            ScrollView {
                VStack(spacing: .zero) {
                    ForEach(shot.joins) { join in
                        TreeNodeView(look: TreeJoinGrid.look(join, in: shot, picked: picked)) {
                            onPick(.join(join.kind))
                        }
                        .padding(.top, Tokens.TreePage.rowPad)
                        .frame(height: tall, alignment: .top)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    static func look(_ join: TreeJoinCell, in shot: TreeShot, picked: TreeKey?) -> TreeNodeLook {
        let name = WordsTreeNodes.joinName(join.kind)
        let cost = WordsTree.joinCost(parts(join, in: shot))
        let small = join.state == .done ? WordsTree.learned : cost
        return TreeNodeLook(
            name: name,
            under: small,
            state: join.state,
            canPay: TreeFind.canPay(join),
            isPicked: picked == .join(join.kind),
            spoken: WordsTree.nodeSpoken(
                name,
                column: WordsTree.joinTab,
                state: join.state,
                under: small
            )
        )
    }

    /// 哪種物資各付幾份，照分頁的順序。
    static func parts(
        _ join: TreeJoinCell,
        in shot: TreeShot
    ) -> [(goods: TribeGoods, amount: Int)] {
        TreeFind.payers(shot, join).map { typeId in
            (TribeRule.goods(TribeRule.god(typeId)), join.parts[typeId] ?? 0)
        }
    }
}
