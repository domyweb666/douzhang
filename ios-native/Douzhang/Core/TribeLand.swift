import Foundation

/// 地塊的規則：清理讀進來的資料、每個標籤的倉庫、每塊地現在怎樣、空地能蓋什麼、幾個村民。
/// 純函式，只讀不寫。三個動作（動工、送、拆）在 TribeLandMoves.swift。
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
    private static func tidy(_ raw: TribePlot) -> TribePlot? {
        guard !raw.typeId.isEmpty,
              let cost = TribeLand.cost(raw.typeId, tier: raw.tier) else { return nil }
        var plot = raw
        plot.parts = fairParts(raw, cost: cost)
        plot.paid = min(max(raw.paid, 0), cost)
        if plot.paid >= cost {
            plot.doneAt = raw.doneAt ?? raw.startedAt
            return plot
        }
        // 小東西與新建築沒有蓋到一半
        guard raw.tier > 0, !CraftKind.isCraft(typeId: raw.typeId) else { return nil }
        plot.doneAt = nil
        return plot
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
    /// trip 帶著據點、招待花掉的與多搬回來的，沒給就只算地塊。
    static func stocks(
        _ state: AppState,
        plots: [Int: TribePlot],
        trip: TripSnapshot? = nil
    ) -> [TribeStock] {
        let earned = Tribe.earned(state)
        let used = spent(plots)
        return state.settings.types.map { type in
            let god = TribeRule.god(type.id)
            let have = (earned[type.id] ?? 0) + (trip?.hauled[type.id] ?? 0)
            let gone = (used[type.id] ?? 0) + (trip?.spent[type.id] ?? 0)
            return TribeStock(
                id: type.id,
                god: god,
                goods: TribeRule.goods(god),
                tagName: type.name,
                color: type.color,
                earned: have,
                spent: gone,
                // 紀錄變少（匯入舊備份、同步）時已花的會比累計多：顯示 0，蓋好的不動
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
        era: TribeEra
    ) -> [TribePlotState] {
        let rows = TribeRule.openRows(era)
        return (0 ..< TribeRule.plotCount).map { index -> TribePlotState in
            guard let plot = plots[index] else {
                let row = index / TribeRule.gridColumns
                return row >= rows ? .locked(TribeRule.eraOpening(row: row)) : .empty
            }
            let made = built(state, plot: plot, plots: plots, stocks: stocks)
            return made.isDone ? .done(made) : .site(made)
        }
    }

    /// 一塊地上的東西。標籤刪掉了：名字與顏色用刪掉時留下的，倉庫沒有它，所以不能再送。
    static func built(
        _ state: AppState,
        plot: TribePlot,
        plots: [Int: TribePlot],
        stocks: [TribeStock]
    ) -> TribeBuilt {
        if let kind = CraftKind(typeId: plot.typeId) {
            return craft(kind, paid: plot.paid)
        }
        let type = Machine.typeOf(state, plot.typeId)
        let god = TribeRule.god(plot.typeId)
        let cost = TribeRule.cost(tier: plot.tier) ?? TribeRule.smallCost
        let balance = stocks.first { $0.id == plot.typeId }?.balance ?? 0
        let isDone = plot.paid >= cost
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
            laterFirst: isDone && hasLater(plots, typeId: plot.typeId, tier: plot.tier)
        )
    }

    /// 同一條線後面還有更高的一棟（蓋好或在蓋）。小東西沒有先後。
    static func hasLater(_ plots: [Int: TribePlot], typeId: String, tier: Int) -> Bool {
        tier > 0 && plots.values.contains { $0.typeId == typeId && $0.tier > tier }
    }

    /// 畫面上幾個村民：只算蓋好的，在蓋的不算；最多 folkMax 個。
    static func folk(_ plots: [TribePlotState]) -> Int {
        let done = plots.compactMap { state -> TribeBuilt? in
            guard case let .done(built) = state else { return nil }
            return built
        }
        let built = done.filter { $0.craft == nil }.map(\.tier)
        let brought = done.compactMap { $0.craft?.folk }.reduce(0, +)
        return min(TribeRule.folkMax, TribeRule.people(built: built) + brought)
    }

    /// 部落真的有幾個人，不設上限。plots 是清理過的。
    static func people(_ plots: [Int: TribePlot]) -> Int {
        let built = plots.values.compactMap { plot -> Int? in
            guard !CraftKind.isCraft(typeId: plot.typeId),
                  let cost = TribeRule.cost(tier: plot.tier), plot.paid >= cost else { return nil }
            return plot.tier
        }
        return TribeRule.people(built: built) + crafts(plots).reduce(0) { $0 + $1.folk }
    }

    // MARK: 空地能蓋什麼

    /// 每條線先大房子（有的話）再小東西，照 stocks 的順序。蓋不起的也列，canStart 是 false。
    static func offers(stocks: [TribeStock], plots: [Int: TribePlot]) -> [TribeOffer] {
        stocks.flatMap { stock -> [TribeOffer] in
            let houses = plots.values.filter { $0.typeId == stock.id && $0.tier > 0 }
            var tiers: [Int] = []
            if let next = nextTier(houses) {
                tiers.append(next)
            }
            tiers.append(0)
            return tiers.compactMap { offer(stock, tier: $0) }
        }
    }

    /// 這條線下一棟是第幾棟；有工地、五棟都有了回 nil。
    /// 平常就是「蓋好幾棟 + 1」；壞資料中間缺一棟時先補缺的，才不會同一棟蓋兩次。
    private static func nextTier(_ houses: [TribePlot]) -> Int? {
        let hasSite = houses.contains { plot in
            plot.paid < (TribeRule.cost(tier: plot.tier) ?? 0)
        }
        guard !hasSite else { return nil }
        let have = Set(houses.map(\.tier))
        return (1 ... TribeRule.tiers).first { !have.contains($0) }
    }

    private static func offer(_ stock: TribeStock, tier: Int) -> TribeOffer? {
        guard let cost = TribeRule.cost(tier: tier) else { return nil }
        return TribeOffer(
            typeId: stock.id,
            god: stock.god,
            goods: stock.goods,
            tagName: stock.tagName,
            color: stock.color,
            tier: tier,
            cost: cost,
            balance: stock.balance,
            // 大房子可以先送一部分；小東西要一次付滿
            canStart: tier == 0 ? stock.balance >= cost : stock.balance > 0
        )
    }
}
