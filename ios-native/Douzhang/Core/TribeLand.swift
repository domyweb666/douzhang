import Foundation

/// 地塊的規則：清理讀進來的資料、每個標籤的倉庫、每塊地現在怎樣、空地能蓋什麼、幾個村民。
/// 純函式，只讀不寫。三個動作（動工、送、拆）在 TribeLandMoves.swift，搬家在 TreeMoves.swift。
enum TribeLand {
    // MARK: 清理

    /// 讀進來的地塊先過這一關：手改過或壞掉的檔不能讓畫面當掉，也不能讓一條線多出一棟。
    /// 照 index 由小到大處理，重複的留前面那一塊。
    static func clean(_ plots: [Int: TribePlot]) -> [Int: TribePlot] {
        var kept: [Int: TribePlot] = [:]
        var tiers: [String: Set<Int>] = [:]
        var sites: Set<String> = []
        for index in plots.keys.sorted() where (0 ..< TribeRule.plotCount).contains(index) {
            guard let raw = plots[index], let plot = tidy(raw) else { continue }
            if plot.tier > 0 {
                let isSite = plot.doneAt == nil
                let isRepeat = tiers[plot.typeId]?.contains(plot.tier) ?? false
                // 同一棟出現兩次、同一條線第二個工地：都丟後面的
                guard !isRepeat, !(isSite && sites.contains(plot.typeId)) else { continue }
                tiers[plot.typeId, default: []].insert(plot.tier)
                if isSite {
                    sites.insert(plot.typeId)
                }
            }
            kept[index] = plot
        }
        return kept
    }

    /// 一塊地自己的數字修好；救不回來的回 nil。前面缺一棟的大房子照留，不沒收。
    /// 價錢降過（12-23、12-24）：付的夾到現在的價錢，多付的自己回到餘額；
    /// 付滿而沒有蓋好時刻的補動工那一刻。不因此寫檔，每台讀到同一份都算出同一個結果。
    private static func tidy(_ raw: TribePlot) -> TribePlot? {
        guard !raw.typeId.isEmpty, let base = cost(raw.typeId, tier: raw.tier),
              let cost = price(raw) else { return nil }
        var plot = raw
        plot.parts = fairParts(raw, cost: cost)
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
            if CraftKind.isCraft(typeId: plot.typeId) {
                sums.merge(plot.parts ?? [:]) { $0 + $1 }
            } else {
                sums[plot.typeId, default: 0] += max(0, plot.paid)
            }
        }
        return sums
    }

    /// 只列現在設定裡有的標籤，照設定的順序。
    /// 餘額＝番茄算的＋技術多給的＋以前地圖搬回來的＋換進來的 − 地塊付的 − 樹上付的 − 換出去的。
    /// trip 是沒掛的地圖在用的（帶著據點、招待花掉的與多搬回來的）；掛著的畫面不傳 trip，
    /// 只把以前搬回來的那一份用 hauled 傳進來（Trip.hauled），花在據點、招待、乾糧的就等於退了。
    static func stocks(
        _ state: AppState,
        plots: [Int: TribePlot],
        trip: TripSnapshot? = nil,
        tree: TreeLog = TreeLog(),
        hauled: [String: Int] = [:]
    ) -> [TribeStock] {
        let earned = Tribe.earned(state, tree: tree)
        let used = spent(plots)
        let lit = Tree.spent(tree)
        let swapped = Tree.swapped(tree)
        // 有 trip 就用它自己算的那一份，兩邊都給也不會算兩次
        let carried = trip?.hauled ?? hauled
        return state.settings.types.map { type in
            let god = TribeRule.god(type.id)
            let have = (earned[type.id] ?? 0) + (carried[type.id] ?? 0) + (swapped[type.id] ?? 0)
            let gone = (used[type.id] ?? 0) + (lit[type.id] ?? 0) + (trip?.spent[type.id] ?? 0)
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
        if let kind = CraftKind(typeId: plot.typeId) {
            return craft(kind, paid: plot.paid)
        }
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

/// 村民。
extension TribeLand {
    /// 畫面上幾個村民：一個起跳，蓋好的每兩樣多一個（在蓋的不算），加技術給的（extra）；
    /// 最多 folkMax 個。12-24 起照科技樹的原型；「第幾棟帶幾個人」只剩沒掛的地圖在用（people）。
    static func folk(_ plots: [TribePlotState], extra: Int = 0) -> Int {
        let done = plots.compactMap { state -> TribeBuilt? in
            guard case let .done(built) = state else { return nil }
            return built
        }
        let more = done.count / TribeRule.folkPerBuilt + max(0, extra)
        return min(TribeRule.folkMax, 1 + more)
    }

    /// 部落真的有幾個人，不設上限。plots 是清理過的。沒掛的地圖（第二隊、搬運）用的。
    static func people(_ plots: [Int: TribePlot]) -> Int {
        let built = plots.values.compactMap { plot -> Int? in
            guard !CraftKind.isCraft(typeId: plot.typeId), isDone(plot) else { return nil }
            return plot.tier
        }
        return TribeRule.people(built: built) + crafts(plots).reduce(0) { $0 + $1.folk }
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
