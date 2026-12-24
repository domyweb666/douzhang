import SwiftUI

/// 一條線的格子：五排，每排三顆方塊排在中間（技術、房子、祭典），方塊與方塊中間是連線。
/// 技術的名字在方塊左邊、祭典的在右邊；房子的名字是疊在方塊下緣的小牌子，牌子下面那條線接到下一棟。
/// 平常剛好放滿、不捲；手機太矮或字放大到放不下時才可以上下捲，節點不會疊在一起。
/// 讀屏一排一排念，每排先房子、再技術、祭典；連線略過。
struct TreeGrid: View {
    var line: TreeLine
    var picked: TreeKey?
    var onPick: (TreeKey) -> Void
    @ScaledMetric(relativeTo: .caption) private var plate = Tokens.PixelTree.plateTall
    @ScaledMetric(relativeTo: .caption) private var head = Tokens.TreePage.head

    var body: some View {
        GeometryReader { proxy in
            let count = line.trunk.count
            let room = proxy.size.height - head - Tokens.PixelTree.headGap
            let labels = PixelTreePlate.hang(plate: plate)
            let tall = TreeGrid.rowHeight(room: room, rows: count, labels: labels)
            ScrollView {
                VStack(spacing: .zero) {
                    heads
                    ForEach(line.trunk.indices, id: \.self) { index in
                        row(index).frame(height: tall, alignment: .top)
                    }
                }
                .padding(.horizontal, Tokens.Layout.item)
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// 一排多高：平分剩下的高度，但不能矮到方塊加下面的牌子放不下。labels 是牌子在方塊下面多出來的高度。
    static func rowHeight(room: CGFloat, rows: Int, labels: CGFloat) -> CGFloat {
        let least = Tokens.PixelTree.tileOuter + labels
        return max(least, room / CGFloat(max(1, rows)))
    }

    /// 欄頭：三個字各對著下面那一欄的方塊。
    private var heads: some View {
        HStack(spacing: Tokens.PixelTree.rope) {
            ForEach([TreeBranch.tech, .learn, .rite], id: \.self) { branch in
                Text(WordsTree.column(branch))
                    .font(Tokens.PixelTree.plateFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.TreePage.nameShrink)
                    .frame(width: Tokens.PixelTree.tileOuter)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: head)
        .padding(.bottom, Tokens.PixelTree.headGap)
        .accessibilityHidden(true)
    }

    private func row(_ index: Int) -> some View {
        HStack(alignment: .top, spacing: .zero) {
            node(line.tech, index, place: .left).accessibilitySortPriority(1)
            rope(TreeRopes.side(line.tech, row: index, in: line))
            trunk(index)
                // 選著的那一圈、付得起的那圈光要蓋在兩邊的連線上面
                .zIndex(1)
                .accessibilitySortPriority(2)
            rope(TreeRopes.side(line.rite, row: index, in: line))
            node(line.rite, index, place: .right)
        }
        .accessibilityElement(children: .contain)
    }

    /// 中間那一欄：房子，下面那條線一路接到下一排的方塊（最後一排沒有）。
    private func trunk(_ index: Int) -> some View {
        VStack(spacing: .zero) {
            node(line.trunk, index, place: .under)
            if let down = TreeRopes.down(line, row: index) {
                TreeRopeLine(look: down, isDown: true)
            }
        }
        .frame(width: Tokens.PixelTree.tileOuter)
    }

    /// 方塊與方塊中間那一段線。沒有線也留一樣寬的空，三顆才對得齊。
    @ViewBuilder
    private func rope(_ look: TreeRopeLook?) -> some View {
        if let look {
            TreeRopeLine(look: look)
                .frame(width: Tokens.PixelTree.rope)
                .padding(.top, Tokens.PixelTree.ropeDrop)
        } else {
            Color.clear.frame(width: Tokens.PixelTree.rope, height: .zero)
        }
    }

    /// 那一欄沒有這一排就留一格空的，三欄才對得齊。
    @ViewBuilder
    private func node(_ cells: [TreeCell], _ row: Int, place: TreeNodePlace) -> some View {
        if cells.indices.contains(row) {
            let cell = cells[row]
            TreeNodeView(look: TreeGrid.look(cell, in: line, picked: picked), place: place) {
                onPick(.node(cell.node))
            }
        } else if place == .under {
            Color.clear.frame(width: Tokens.PixelTree.tileOuter, height: .zero)
        } else {
            Color.clear.frame(maxWidth: .infinity, maxHeight: .zero)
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
            share: cell.share,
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

    /// 那行小字（房子的只給讀屏念，格子裡不寫）。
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

/// 「合」那一頁：三顆排在中間，兩邊畫出要先蓋好的那兩棟（還沒蓋的是剪影、寫還沒蓋），中間用線接起來。
/// 兩種物資各付一半，中間那顆的牌子下面寫各要幾份。讀屏每排先念中間那顆，再念兩邊。
struct TreeJoinGrid: View {
    var shot: TreeShot
    var picked: TreeKey?
    var onPick: (TreeKey) -> Void
    @ScaledMetric(relativeTo: .caption) private var labels = Tokens.PixelTree.joinUnder

    var body: some View {
        GeometryReader { proxy in
            let tall = TreeGrid.rowHeight(
                room: proxy.size.height,
                rows: shot.joins.count,
                labels: labels
            )
            ScrollView {
                VStack(spacing: .zero) {
                    ForEach(shot.joins) { join in
                        row(join).frame(height: tall, alignment: .top)
                    }
                }
                .frame(maxWidth: .infinity)
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func row(_ join: TreeJoinCell) -> some View {
        let look = TreeJoinGrid.look(join, in: shot, picked: picked)
        let sides = PixelTreeJoin.sides(join, in: shot)
        let rope = TreeRopes.join(join)
        return VStack(spacing: Tokens.Layout.tight) {
            HStack(alignment: .top, spacing: .zero) {
                side(sides.first)
                wire(rope)
                TreeNodeView(look: look, place: .apart) { onPick(.join(join.kind)) }
                    .zIndex(1)
                    .accessibilitySortPriority(1)
                wire(rope)
                side(sides.dropFirst().first)
            }
            Text(look.under)
                .font(Tokens.PixelTree.underFont)
                .monospacedDigit()
                .foregroundStyle(Tokens.Pixel.inkSub)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.TreePage.nameShrink)
                // 中間那顆讀屏已經念過這一行
                .accessibilityHidden(true)
        }
        .padding(.top, Tokens.PixelTree.headGap)
        .padding(.horizontal, Tokens.Layout.item)
        .accessibilityElement(children: .contain)
    }

    private func wire(_ look: TreeRopeLook) -> some View {
        TreeRopeLine(look: look)
            .frame(width: Tokens.PixelTree.joinRope)
            .padding(.top, Tokens.PixelTree.ropeDrop)
    }

    /// 規則表每一顆都有兩邊；萬一少了就留一樣寬的空，中間那顆才不會歪。
    @ViewBuilder
    private func side(_ side: PixelTreeSide?) -> some View {
        if let side {
            PixelTreeSideView(side: side)
        } else {
            Color.clear.frame(width: Tokens.PixelTree.sideOuter, height: .zero)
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
