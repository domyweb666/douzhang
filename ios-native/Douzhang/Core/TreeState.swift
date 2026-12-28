import Foundation

/// 一條線地上的大房子：第幾棟在不在、蓋好沒、會不會蓋。
struct TreeHouses {
    let typeId: String
    private var byTier: [Int: TribePlot] = [:]

    /// 照地塊編號由小到大，同一棟出現兩次看前面那一塊（清理過的地塊不會有兩次）。
    init(_ typeId: String, plots: [Int: TribePlot]) {
        self.typeId = typeId
        for index in plots.keys.sorted() {
            guard let plot = plots[index], plot.tier > 0,
                  TreeHouses.belongs(plot, to: typeId),
                  byTier[plot.tier] == nil else { continue }
            byTier[plot.tier] = plot
        }
    }

    /// 一棵樹蓋的 typeId 只管顏色，看它是哪位神的。
    private static func belongs(_ plot: TribePlot, to typeId: String) -> Bool {
        guard let item = plot.item.flatMap({ GroveItem($0) }) else {
            return plot.typeId == typeId
        }
        return item.god == TribeRule.god(typeId)
    }

    func isStanding(row: Int) -> Bool {
        byTier[row + 1] != nil
    }

    func isBuilt(row: Int) -> Bool {
        byTier[row + 1].map { TribeLand.isDone($0) } ?? false
    }

    /// 工地蓋到幾成；沒有這一棟、已經蓋好回 nil。
    func share(row: Int) -> Double? {
        guard let plot = byTier[row + 1], let cost = TribeLand.price(plot), cost > 0,
              plot.paid < cost else { return nil }
        return Double(max(0, plot.paid)) / Double(cost)
    }

    /// 第 row 排（0 起）的房子會蓋了：第 1 棟開局就會；學過；
    /// 或地上已經有這一棟或更後面的一棟（改版前就蓋到這裡的人不用補學）。
    func knows(row: Int, in log: TreeLog) -> Bool {
        if row <= 0 || (byTier.keys.max() ?? 0) > row {
            return true
        }
        let node = TreeNode(typeId: typeId, branch: .learn, row: row)
        return log.nodes[TreeKey.node(node).text] != nil
    }
}

/// 科技樹的規則：每一格現在怎樣（這個檔）、點一顆與換物資（TreeMoves.swift）。純函式，只讀不寫。
enum Tree {
    /// 舊的樹頁在新的做好之前還看這一份：一個標籤一頁，餘額是那個標籤那種物資的。
    /// 點亮已經拿掉了（付的全退，還能點就是白拿）；新的樹看 TribeSnapshot.grove。
    static func shot(
        _ state: AppState,
        stocks: [TribeStock],
        sheet: TribeSheet,
        tally: GroveTally,
        ready: Int
    ) -> TreeShot {
        let effects = TreeEffects(sheet.tree)
        let tags = state.settings.types.compactMap { type -> TribeStock? in
            let goods = Grove.goods(typeId: type.id)
            guard var stock = stocks.first(where: { $0.goods == goods }) else { return nil }
            stock.id = type.id
            stock.tagName = type.name
            stock.color = type.color
            return stock
        }
        let lines = tags.map { stock in
            TreeLineMaker(stock: stock, plots: sheet.plots, log: sheet.tree, effects: effects).line
        }
        return TreeShot(
            lines: lines,
            joins: TreeJoinKind.allCases.map {
                join($0, stocks: tags, plots: sheet.plots, tree: sheet.tree)
            },
            ready: ready,
            swapRate: tally.land.swapRate,
            shows: Grove.shows(tally.sacks, tree: sheet.tree)
        )
    }

    // MARK: 合

    /// 「合」的一邊：哪個標籤付、那一棟蓋好沒。標籤不在設定裡就沒有倉庫。
    private struct Side {
        var typeId: String
        var stock: TribeStock?
        var isBuilt: Bool
    }

    private static func join(
        _ kind: TreeJoinKind,
        stocks: [TribeStock],
        plots: [Int: TribePlot],
        tree: TreeLog
    ) -> TreeJoinCell {
        var cell = TreeJoinCell(kind: kind, state: .locked, parts: [:], need: [:], waits: [])
        if let buy = tree.nodes[TreeKey.join(kind).text] {
            cell.state = .done
            cell.parts = buy.parts
            return cell
        }
        let half = TreeRule.joinCost / TreeRule.joinSides
        let sides = TreeTable.gods(kind).map { side($0, stocks: stocks, plots: plots) }
        for side in sides {
            if !side.isBuilt {
                let node = TreeNode(typeId: side.typeId, branch: .learn, row: TreeRule.joinRow)
                cell.waits.append(node)
            }
            guard let stock = side.stock else { continue }
            cell.parts[stock.id] = half
            if stock.balance < half {
                cell.need[stock.id] = half - stock.balance
            }
        }
        let isOpen = cell.waits.isEmpty && cell.parts.count == sides.count
        cell.state = isOpen ? .open : .locked
        return cell
    }

    private static func side(
        _ god: TribeGod,
        stocks: [TribeStock],
        plots: [Int: TribePlot]
    ) -> Side {
        func isBuilt(_ stock: TribeStock) -> Bool {
            TreeHouses(stock.id, plots: plots).isBuilt(row: TreeRule.joinRow)
        }
        if let typeId = TreeTable.presetId(god) {
            let stock = stocks.first { $0.id == typeId }
            return Side(typeId: typeId, stock: stock, isBuilt: stock.map(isBuilt) ?? false)
        }
        // 自訂標籤：第 2 棟蓋好的裡面挑餘額最多的，一樣多照設定的順序（所以只有「更多」才換）
        let customs = stocks.filter { $0.god == .nameless }
        var best: TribeStock?
        for stock in customs where isBuilt(stock) && stock.balance > (best?.balance ?? -1) {
            best = stock
        }
        if let best {
            return Side(typeId: best.id, stock: best, isBuilt: true)
        }
        // 一個自訂標籤都沒有：標籤編號留空，畫面寫「任何一個自訂標籤的長屋」
        return Side(typeId: customs.first?.id ?? "", stock: customs.first, isBuilt: false)
    }
}

extension TreeLine {
    /// 這一頁現在點得起幾顆。
    var hotCells: Int {
        (trunk + tech + rite).filter { $0.state == .open && $0.need == 0 }.count
    }
}

/// 把一個標籤的那一頁排出來。
private struct TreeLineMaker {
    let stock: TribeStock
    let houses: TreeHouses
    let log: TreeLog
    let effects: TreeEffects

    init(stock: TribeStock, plots: [Int: TribePlot], log: TreeLog, effects: TreeEffects) {
        self.stock = stock
        self.log = log
        self.effects = effects
        houses = TreeHouses(stock.id, plots: plots)
    }

    var line: TreeLine {
        let trunk = TreeRule.rows.map { cell(.learn, $0) }
        let tech = TreeRule.rows.map { cell(.tech, $0) }
        let rite = TreeRule.rows.map { cell(.rite, $0) }
        let built = trunk.filter { $0.state == .built }.count
        let done = (tech + rite).filter { $0.state == .done }.count
        var made = TreeLine(
            stock: stock,
            trunk: trunk,
            tech: tech,
            rite: rite,
            lit: built + done,
            isHot: false,
            buildCosts: TreeRule.rows.compactMap { effects.buildCost(stock.id, tier: $0 + 1) }
        )
        made.isHot = made.hotCells > 0
        return made
    }

    private func cell(_ branch: TreeBranch, _ row: Int) -> TreeCell {
        let node = TreeNode(typeId: stock.id, branch: branch, row: row)
        let state = branch == .learn ? trunk(row) : side(node)
        let cost = effects.cost(node) ?? 0
        let isWaiting = state == .locked || state == .open
        return TreeCell(
            node: node,
            state: state,
            cost: cost,
            need: isWaiting ? max(0, cost - stock.balance) : 0,
            isFar: state == .locked && isFar(node),
            share: branch == .learn ? houses.share(row: row) : nil,
            perk: TreeTable.perk(node),
            show: TreeTable.show(node)
        )
    }

    /// 主幹：地上蓋好了、在蓋、會蓋了、可以學、還不能學。
    private func trunk(_ row: Int) -> TreeState {
        if houses.isBuilt(row: row) {
            return .built
        }
        if houses.isStanding(row: row) {
            return .site
        }
        if houses.knows(row: row, in: log) {
            return .learned
        }
        return houses.isBuilt(row: row - 1) ? .open : .locked
    }

    /// 技術、祭典：點過了、同一排的房子蓋好了、還沒。
    private func side(_ node: TreeNode) -> TreeState {
        if log.nodes[TreeKey.node(node).text] != nil {
            return .done
        }
        return houses.isBuilt(row: node.row) ? .open : .locked
    }

    /// 更後面：主幹是上一棟也還不能學；技術與祭典是同一排的房子連會蓋都還不會。
    private func isFar(_ node: TreeNode) -> Bool {
        if node.branch == .learn {
            return node.row > 0 && trunk(node.row - 1) == .locked
        }
        let house = trunk(node.row)
        return house == .locked || house == .open
    }
}
