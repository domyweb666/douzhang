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
    /// 一棵樹蓋的一次付清，付多少就是多少。
    static func price(_ plot: TribePlot) -> Int? {
        if plot.item != nil {
            return max(0, plot.paid)
        }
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

    /// 六種物資各一份，照 TribeGoods.allCases。flow 是 Grove.flow。
    static func stocks(_ state: AppState, flow: GroveFlow) -> [TribeStock] {
        TribeGoods.allCases.map { goods in
            let god = GroveTable.gods.first { TribeRule.goods($0) == goods } ?? .nameless
            let have = flow.into[goods] ?? 0
            let gone = flow.out[goods] ?? 0
            let first = state.settings.types.first { Grove.goods(typeId: $0.id) == goods }
            let type = first ?? Machine.typeOf(state, TreeTable.presetId(god) ?? "")
            return TribeStock(
                id: goods.rawValue,
                god: god,
                goods: goods,
                tagName: type.name,
                color: type.color,
                earned: have,
                spent: gone,
                // 紀錄變少（匯入舊備份、同步）、兩台離線各花同一批：已花的會比累計多，
                // 顯示 0，蓋好的不動，之後賺的先補洞
                balance: max(0, have - gone)
            )
        }
    }

    // MARK: 每塊地

    /// 固定 plotCount 個。rows 是地開了幾排（GroveLand.landRows）。有東西的就算在還沒開的那幾排也照畫（舊版升級來的會排到後面）。
    static func states(
        _ state: AppState,
        plots: [Int: TribePlot],
        stocks: [TribeStock],
        rows: Int
    ) -> [TribePlotState] {
        (0 ..< TribeRule.plotCount).map { index -> TribePlotState in
            guard let plot = plots[index] else {
                let row = index / TribeRule.gridColumns
                return row >= rows ? .locked(TribeRule.eraOpening(row: row)) : .empty
            }
            let made = built(state, plot: plot, stocks: stocks)
            return made.isDone ? .done(made) : .site(made)
        }
    }

    /// 這塊地上的東西是哪位神的：一棵樹蓋的看 item，typeId 只管顏色。
    static func god(_ plot: TribePlot) -> TribeGod {
        plot.item.flatMap { GroveItem($0) }?.god ?? TribeRule.god(plot.typeId)
    }

    /// 一塊地上的東西。標籤刪掉了：名字與顏色用刪掉時留下的。
    static func built(
        _ state: AppState,
        plot: TribePlot,
        stocks: [TribeStock]
    ) -> TribeBuilt {
        let type = Machine.typeOf(state, plot.typeId)
        let god = god(plot)
        let goods = TribeRule.goods(god)
        let cost = price(plot) ?? TribeRule.smallCost
        let balance = stocks.first { $0.goods == goods }?.balance ?? 0
        let isDone = plot.paid >= cost
        return TribeBuilt(
            typeId: plot.typeId,
            god: god,
            goods: goods,
            tagName: type.name,
            color: type.color,
            tier: plot.tier,
            paid: plot.paid,
            cost: cost,
            canGive: isDone ? 0 : max(0, min(balance, cost - plot.paid)),
            isRooted: isDone && GroveItem(plot: plot) != nil,
            parts: Grove.paid(plot)
        )
    }
}

/// 哪塊地上的哪一樣。合併時同一塊地可以有好幾樣，還沒挑。
struct TribeLot {
    var index: Int
    var plot: TribePlot
}

/// 村民。
extension TribeLand {
    /// 畫面上幾個村民：一個起跳，蓋好的每兩樣多一個（在蓋的不算），加房子給的（extra）；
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
    /// 蓋得起的 → 下一樣 → 其他開了的 → 六種小東西。沒開的、蓋好的、有工地的不列。
    /// paint 是蓋下去的顏色：最後收下那一趟的標籤。
    static func offers(
        _ grove: GroveShot,
        land: GroveLand,
        stocks: [TribeStock],
        paint: TagType
    ) -> [TribeOffer] {
        let open = grove.cells.filter { $0.state == .ready || $0.state == .open }
        let houses = open.stableSorted { cell in
            if cell.state == .ready {
                return 0
            }
            return cell.item == grove.next.item ? 1 : 2
        }.map { offer($0.item, need: $0.need, lack: $0.lack, paint: paint) }
        let small = stocks.map { stock -> TribeOffer in
            let item = GroveItem(god: stock.god, tier: 0)
            let need = land.price(item)
            let cost = need[stock.goods] ?? TribeRule.smallCost
            let short = cost - stock.balance
            var made = offer(
                item,
                need: need,
                lack: short > 0 ? [stock.goods: short] : [:],
                paint: paint
            )
            made.balance = stock.balance
            return made
        }
        return houses + small
    }

    private static func offer(
        _ item: GroveItem,
        need: [TribeGoods: Int],
        lack: [TribeGoods: Int],
        paint: TagType
    ) -> TribeOffer {
        let cost = need.values.reduce(0, +)
        return TribeOffer(
            item: item,
            typeId: paint.id,
            god: item.god,
            goods: TribeRule.goods(item.god),
            tagName: paint.name,
            color: paint.color,
            tier: item.tier,
            cost: cost,
            // 差的用真的負數算，可能比要的還多
            balance: max(0, cost - lack.values.reduce(0, +)),
            canStart: lack.isEmpty,
            need: need,
            lack: lack
        )
    }
}
