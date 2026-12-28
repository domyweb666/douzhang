import Foundation

/// 地塊的規則：清理讀進來的資料、每個標籤的倉庫、每塊地現在怎樣、空地能蓋什麼、幾個村民。
/// 純函式，只讀不寫。三個動作（動工、送、拆）在 TribeLandMoves.swift，搬家在 TreeMoves.swift。
enum TribeLand {
    // MARK: 價錢與清理

    /// 地圖的新建築（12-24 前湊出東西才蓋得成的）：標籤編號那一欄寫 "craft-<編號>"。
    /// 地圖收起來了，讀到就丟掉，付的明細跟著地塊一起不見，物資就回到各自的標籤。
    static func isCraft(_ typeId: String) -> Bool {
        typeId.hasPrefix("craft-")
    }

    /// 這塊地上的東西原價幾份；第幾棟不對、地圖的新建築回 nil，clean 靠這個把它們丟掉。
    static func cost(_ typeId: String, tier: Int) -> Int? {
        isCraft(typeId) ? nil : TribeRule.cost(tier: tier)
    }

    /// 讀進來的地塊先過這一關：手改過或壞掉的檔不能讓畫面當掉，也不能讓一條線多出一棟。
    /// 只給沒有 item 的舊寫法；讀檔與合併一律走 GroveItem.clean。
    static func clean(_ plots: [Int: TribePlot]) -> [Int: TribePlot] {
        let lots = plots.compactMap { index, raw in
            tidy(raw).map { TribeLot(index: index, plot: $0) }
        }
        return unique(lots, marks: [:])
    }

    /// 修好的地塊裡，一塊地只留一樣，同一棟、同一條線的工地也只留一塊：照 ranks 的順序，前面的留。
    /// 留的那一塊搬走、送滿之後只會排得更前面，所以拿到誰的舊檔，都不會兩塊一起不見。
    static func unique(_ lots: [TribeLot], marks: [Int: Millis]) -> [Int: TribePlot] {
        var kept: [Int: TribePlot] = [:]
        var houses: Set<String> = []
        var sites: Set<String> = []
        let range = 0 ..< TribeRule.plotCount
        let sorted = lots.filter { range.contains($0.index) }
            .sorted { ranks($0, before: $1, marks: marks) }
        for lot in sorted where kept[lot.index] == nil {
            let plot = lot.plot
            if plot.tier > 0 {
                let house = GroveItem(plot: plot)?.text ?? "\(plot.typeId)/\(plot.tier)"
                let isSite = plot.doneAt == nil
                guard !houses.contains(house),
                      !(isSite && sites.contains(plot.typeId)) else { continue }
                houses.insert(house)
                if isSite {
                    sites.insert(plot.typeId)
                }
            }
            kept[lot.index] = plot
        }
        return kept
    }

    /// 蓋好的先於工地，再來最後一次動的時刻晚的、編號小的；同一塊地照內容的字比、取大的：
    /// 誰贏不重要，重要的是每台挑到同一個。
    private static func ranks(
        _ one: TribeLot,
        before two: TribeLot,
        marks: [Int: Millis]
    ) -> Bool {
        let isDone = one.plot.doneAt != nil
        if isDone != (two.plot.doneAt != nil) {
            return isDone
        }
        let first = time(one, marks: marks)
        let second = time(two, marks: marks)
        if first != second {
            return first > second
        }
        if one.index != two.index {
            return one.index < two.index
        }
        return SyncJoin.precedes(TribeJoin.words(two.plot), TribeJoin.words(one.plot))
    }

    private static func time(_ lot: TribeLot, marks: [Int: Millis]) -> Millis {
        (marks[lot.index] ?? lot.plot.doneAt ?? lot.plot.startedAt).rounded(.down)
    }

    /// 一塊地自己的數字修好；救不回來的回 nil。前面缺一棟的大房子照留，不沒收。
    /// 價錢降過（12-23、12-24）：付的夾到現在的價錢，多付的自己回到餘額；
    /// 付滿而沒有蓋好時刻的補動工那一刻。不因此寫檔，每台讀到同一份都算出同一個結果。
    static func tidy(_ raw: TribePlot) -> TribePlot? {
        guard !raw.typeId.isEmpty, let base = cost(raw.typeId, tier: raw.tier),
              let cost = price(raw) else { return nil }
        var plot = raw
        // 付的明細只有地圖的新建築有
        plot.parts = nil
        // 記的價錢不在收的範圍內、跟原價一樣：都拿掉，同一棟每台寫出來才一樣
        plot.cost = cost == base ? nil : cost
        plot.paid = min(max(raw.paid, 0), cost)
        if plot.paid >= cost {
            plot.doneAt = raw.doneAt ?? raw.startedAt
            return plot
        }
        // 小東西沒有蓋到一半
        guard raw.tier > 0 else { return nil }
        plot.doneAt = nil
        return plot
    }

    /// 這塊地上的東西要幾份：動工時記了價錢（而且在收的範圍內）就照它，沒有就是原價。
    /// 不認得的（第幾棟不對、新建築）回 nil。
    static func price(_ plot: TribePlot) -> Int? {
        guard let base = cost(plot.typeId, tier: plot.tier) else { return nil }
        guard let own = plot.cost, let range = TreeRule.costRange(tier: plot.tier),
              range.contains(own) else { return base }
        return own
    }

    /// 付滿了。不認得的東西不算。
    static func isDone(_ plot: TribePlot) -> Bool {
        price(plot).map { plot.paid >= $0 } ?? false
    }

    // MARK: 倉庫

    /// 每個標籤已經投進地塊幾份（含還在蓋的）。
    static func spent(_ plots: [Int: TribePlot]) -> [String: Int] {
        var sums: [String: Int] = [:]
        for plot in plots.values {
            sums[plot.typeId, default: 0] += max(0, plot.paid)
        }
        return sums
    }

    /// 只列現在設定裡有的標籤，照設定的順序。
    /// 餘額＝番茄算的＋技術多給的＋以前地圖搬回來的＋換進來的 − 地塊付的 − 樹上付的 − 換出去的。
    /// 以前搬回來的那一份用 hauled 傳進來（Trip.hauled）。
    static func stocks(
        _ state: AppState,
        plots: [Int: TribePlot],
        tree: TreeLog = TreeLog(),
        hauled: [String: Int] = [:]
    ) -> [TribeStock] {
        let earned = Tribe.earned(state, tree: tree)
        let used = spent(plots)
        let lit = Tree.spent(tree)
        let swapped = Tree.swapped(tree)
        return state.settings.types.map { type in
            let god = TribeRule.god(type.id)
            let have = (earned[type.id] ?? 0) + (hauled[type.id] ?? 0) + (swapped[type.id] ?? 0)
            let gone = (used[type.id] ?? 0) + (lit[type.id] ?? 0)
            return TribeStock(
                id: type.id,
                god: god,
                goods: TribeRule.goods(god),
                tagName: type.name,
                color: type.color,
                earned: have,
                spent: gone,
                // 紀錄變少（匯入舊備份、同步）、兩台離線各花同一批：已花的會比累計多，
                // 顯示 0，蓋好的、點過的不動，之後賺的先補洞
                balance: max(0, have - gone)
            )
        }
    }

    // MARK: 每塊地

    /// 固定 plotCount 個。有東西的就算在還沒開的那幾排也照畫（舊版升級來的會排到後面）。
    static func states(
        _ state: AppState,
        plots: [Int: TribePlot],
        stocks: [TribeStock],
        era: TribeEra,
        tree: TreeLog = TreeLog()
    ) -> [TribePlotState] {
        let rows = TribeRule.openRows(era)
        return (0 ..< TribeRule.plotCount).map { index -> TribePlotState in
            guard let plot = plots[index] else {
                let row = index / TribeRule.gridColumns
                return row >= rows ? .locked(TribeRule.eraOpening(row: row)) : .empty
            }
            let made = built(state, plot: plot, plots: plots, stocks: stocks, tree: tree)
            return made.isDone ? .done(made) : .site(made)
        }
    }

    /// 一塊地上的東西。標籤刪掉了：名字與顏色用刪掉時留下的，倉庫沒有它，所以不能再送。
    static func built(
        _ state: AppState,
        plot: TribePlot,
        plots: [Int: TribePlot],
        stocks: [TribeStock],
        tree: TreeLog = TreeLog()
    ) -> TribeBuilt {
        let type = Machine.typeOf(state, plot.typeId)
        let god = TribeRule.god(plot.typeId)
        let cost = price(plot) ?? TribeRule.smallCost
        let balance = stocks.first { $0.id == plot.typeId }?.balance ?? 0
        let isDone = plot.paid >= cost
        let opened = opens(plot.typeId, tier: plot.tier)
        return TribeBuilt(
            typeId: plot.typeId,
            god: god,
            goods: TribeRule.goods(god),
            tagName: type.name,
            color: type.color,
            tier: plot.tier,
            paid: plot.paid,
            cost: cost,
            canGive: isDone ? 0 : max(0, min(balance, cost - plot.paid)),
            laterFirst: isDone && hasLater(plots, typeId: plot.typeId, tier: plot.tier),
            isRooted: isDone && opened.contains { tree.nodes[TreeKey.node($0).text] != nil },
            opens: opened
        )
    }

    /// 同一條線後面還有更高的一棟（蓋好或在蓋）。小東西沒有先後。
    static func hasLater(_ plots: [Int: TribePlot], typeId: String, tier: Int) -> Bool {
        tier > 0 && plots.values.contains { $0.typeId == typeId && $0.tier > tier }
    }

    /// 第 tier 棟蓋好之後開出樹上的哪幾顆：同一排的技術、祭典，與下一棟的蓋法（最後一棟沒有）。
    /// 小東西、第幾棟不對的是空的。
    static func opens(_ typeId: String, tier: Int) -> [TreeNode] {
        let row = tier - 1
        guard TreeRule.rows.contains(row) else { return [] }
        var nodes = [
            TreeNode(typeId: typeId, branch: .tech, row: row),
            TreeNode(typeId: typeId, branch: .rite, row: row),
        ]
        if TreeRule.rows.contains(row + 1) {
            nodes.append(TreeNode(typeId: typeId, branch: .learn, row: row + 1))
        }
        return nodes
    }
}

/// 哪塊地上的哪一樣。合併時同一塊地可以有好幾樣，還沒挑。
struct TribeLot {
    var index: Int
    var plot: TribePlot
}

/// 村民。
extension TribeLand {
    /// 畫面上幾個村民：一個起跳，蓋好的每兩樣多一個（在蓋的不算），加技術給的（extra）；
    /// 最多 folkMax 個。12-24 起照科技樹的原型。
    static func folk(_ plots: [TribePlotState], extra: Int = 0) -> Int {
        let done = plots.compactMap { state -> TribeBuilt? in
            guard case let .done(built) = state else { return nil }
            return built
        }
        let more = done.count / TribeRule.folkPerBuilt + max(0, extra)
        return min(TribeRule.folkMax, 1 + more)
    }
}

/// 空地能蓋什麼。
extension TribeLand {
    /// 每條線先大房子（有的話）再小東西，照 stocks 的順序。蓋不起的也列，canStart 是 false。
    /// 下一棟還不會蓋的也列，gate 是要先學的那一顆。價錢已經算進學到的折扣。
    static func offers(
        stocks: [TribeStock],
        plots: [Int: TribePlot],
        tree: TreeLog = TreeLog()
    ) -> [TribeOffer] {
        let effects = TreeEffects(tree)
        return stocks.flatMap { stock -> [TribeOffer] in
            let houses = TreeHouses(stock.id, plots: plots)
            var tiers: [Int] = []
            if let next = houses.nextTier {
                tiers.append(next)
            }
            tiers.append(0)
            return tiers.compactMap { tier -> TribeOffer? in
                guard let cost = effects.buildCost(stock.id, tier: tier) else { return nil }
                let isKnown = tier == 0 || houses.knows(row: tier - 1, in: tree)
                return offer(stock, tier: tier, cost: cost, isKnown: isKnown)
            }
        }
    }

    private static func offer(
        _ stock: TribeStock,
        tier: Int,
        cost: Int,
        isKnown: Bool
    ) -> TribeOffer {
        // 大房子可以先送一部分；小東西要一次付滿
        let isEnough = tier == 0 ? stock.balance >= cost : stock.balance > 0
        return TribeOffer(
            typeId: stock.id,
            god: stock.god,
            goods: stock.goods,
            tagName: stock.tagName,
            color: stock.color,
            tier: tier,
            cost: cost,
            balance: stock.balance,
            canStart: isKnown && isEnough,
            gate: isKnown ? nil : TreeNode(typeId: stock.id, branch: .learn, row: tier - 1)
        )
    }
}
