import Foundation

/// 蓋這一樣用到的一顆番茄。
struct TribeSource: Equatable, Identifiable {
    /// 那顆的編號（Tribe.key(of:)）
    var key: String
    /// 收下的時刻（keptAt）
    var time: Millis
    var doing: String
    var minutes: Double
    /// 這顆有幾份用在這一樣上（取整數，至少 1）
    var amount: Int

    var id: String {
        key
    }
}

/// 一個標籤的累計線上的一段 [from, upto)，單位是份。
private struct TribeReach {
    var from: Double
    var upto: Double

    /// 跟另一段疊到多長；沒疊到是 0 或負的。
    func overlap(_ other: TribeReach) -> Double {
        min(upto, other.upto) - max(from, other.from)
    }
}

/// 一顆番茄在它那個標籤的累計線上佔哪一段。
private struct TribeShare {
    var bean: Bean
    var reach: TribeReach
}

/// 累計線上不是番茄、也不是要查的那塊地的一筆：哪一刻、幾份。
/// 花掉的那一邊是地塊（plot 有值）與樹上花的；進來的那一邊是換物資換進來的。
private struct TribeLump {
    var time: Double
    var amount: Double
    var plot: Int?
}

/// 點房子看是哪幾顆番茄蓋的。物資在同一個標籤裡不分彼此，地塊只記付了幾份，
/// 所以用先進先出推回去：番茄照收下的先後各佔一段，地塊照動工的先後各佔一段，疊到的就是。
/// 純函式，只讀不寫。拆掉一塊地之後，別塊的來源會往前遞補，這是預期的。
/// 有樹之後（2026-12-24）兩邊都多了東西：技術多給的、開包多帶的算進那一趟佔的長度；
/// 樹上花的（點亮、換出去）照時刻排進花掉的那一邊，只佔位子不列；
/// 換進來的、以前地圖搬回來的對不到趟，在進來的那一邊佔一段空的。
/// 對不準的時候寧可少列：空的那一段排得早，地塊只會對到比較早的趟，不會對到蓋好之後才收的。
extension TribeLand {
    /// 第 plot 塊地是哪幾顆番茄蓋的：新的在前。空地、對不到回空的。
    /// 紀錄變少（已花比累計多）時排後面的地塊會一顆都對不到，也是回空的。
    /// tree、hauled 要跟倉庫用同一份（TribeBook.tree、TribeBook.hauled）；
    /// 沒給就當沒有樹、沒有搬回來的，算法跟加樹以前一樣。
    static func sources(
        _ state: AppState,
        plots: [Int: TribePlot],
        at plot: Int,
        tree: TreeLog = TreeLog(),
        hauled: [String: Int] = [:]
    ) -> [TribeSource] {
        guard let target = plots[plot],
              let reach = span(of: plot, in: plots, tree: tree) else { return [] }
        let carried = Double(max(0, hauled[target.typeId] ?? 0))
        let found = shares(state, typeId: target.typeId, tree: tree, carried: carried)
            .compactMap { source($0, within: reach) }
        // 先後是照日期鍵走的，回傳要照收下的時刻：同一刻的，後收的在前
        return Array(found.stableSorted { $0.time }.reversed())
    }

    /// 這塊地在它那個標籤的累計線上佔哪一段：同一個標籤的地塊照動工時刻排，一樣就照 index，
    /// 前面幾塊付的加起來就是起點。標籤刪掉了也照算（只看地塊上記的標籤編號）。
    /// 樹上花的照它自己的時刻排進來；同一刻的地塊在前（沒有樹時順序跟以前一樣）。
    private static func span(
        of plot: Int,
        in plots: [Int: TribePlot],
        tree: TreeLog
    ) -> TribeReach? {
        guard let target = plots[plot] else { return nil }
        let line = plots.keys.sorted().filter { plots[$0]?.typeId == target.typeId }
        var lumps = line.map { index in
            TribeLump(
                time: started(plots[index]),
                amount: Double(max(0, plots[index]?.paid ?? 0)),
                plot: index
            )
        }
        lumps += treeSpends(tree, typeId: target.typeId)
        var from = 0.0
        for lump in lumps.stableSorted(by: { $0.time }) {
            if lump.plot == plot {
                return TribeReach(from: from, upto: from + lump.amount)
            }
            from += lump.amount
        }
        return nil
    }

    /// 排序用的動工時刻。壞掉的（NaN、無限大）當 0，排序才不會亂。
    private static func started(_ plot: TribePlot?) -> Double {
        guard let time = plot?.startedAt, time.isFinite else { return 0 }
        return time
    }

    /// 這個標籤在樹上花的：點亮節點付的、換物資給出去的。跟 Tree.spent 同一條：不認得的鍵不算。
    /// 鍵先排過，同一刻的幾筆每次先後才相同。
    private static func treeSpends(_ tree: TreeLog, typeId: String) -> [TribeLump] {
        var found: [TribeLump] = []
        for text in tree.nodes.keys.sorted() where TreeKey(text) != nil {
            guard let buy = tree.nodes[text], let amount = buy.parts[typeId],
                  amount > 0 else { continue }
            let time = buy.time.isFinite ? buy.time : 0
            found.append(TribeLump(time: time, amount: Double(amount), plot: nil))
        }
        for text in tree.swaps.keys.sorted() {
            guard let swap = tree.swaps[text], swap.from == typeId, swap.gave > 0 else { continue }
            found.append(TribeLump(time: stamp(text), amount: Double(swap.gave), plot: nil))
        }
        return found
    }

    /// 這個標籤換進來的，照換的那一刻由早到晚。
    private static func swapsIn(_ tree: TreeLog, typeId: String) -> [TribeLump] {
        var found: [TribeLump] = []
        for text in tree.swaps.keys.sorted() {
            guard let swap = tree.swaps[text], swap.into == typeId, swap.got > 0 else { continue }
            found.append(TribeLump(time: stamp(text), amount: Double(swap.got), plot: nil))
        }
        return found.stableSorted { $0.time }
    }

    /// 換物資的鍵是那一刻的整毫秒；讀不出來的當 0（排最前面，是少列的那一邊）。
    private static func stamp(_ text: String) -> Double {
        guard let time = Double(text), time.isFinite else { return 0 }
        return time
    }

    /// 這個標籤的每一顆各佔哪一段，照先進先出的順序。
    /// 走法跟 Tribe.powerByType 一模一樣：日期鍵由小到大、同一天照收下時刻、每日上限用 dayPower、
    /// 歸屬用 Tribe.owner，所以沒有樹時最後一顆的終點就是 powerByType 的那個數（取整數就是倉庫的累計）。
    /// 不用 Tribe.sortedBeans：它是全部照時刻排，跨日的邊界（換時區、手改的檔）先後可能跟這裡不同，
    /// 每日上限是照日期鍵那一格算的，順序不一樣累計就對不上。
    /// carried 是以前地圖搬回來的：不知道是哪一刻進來的，整段空在最前面。
    /// 換進來的在換的那一刻之後收下的第一趟前面空一段。技術多給的、開包多帶的加在那一趟自己的長度上。
    private static func shares(
        _ state: AppState,
        typeId: String,
        tree: TreeLog,
        carried: Double
    ) -> [TribeShare] {
        var bonus = Tribe.extras(state, tree: tree, sacks: Tribe.sacks(state))
        var gifts = swapsIn(tree, typeId: typeId)[...]
        var found: [TribeShare] = []
        var total = carried
        for key in state.days.keys.sorted() {
            let beans = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = Tribe.minutes(bean)
                let gain = Tribe.dayPower(used: used, add: add)
                used += add
                guard Tribe.owner(state, bean).id == typeId else { continue }
                while let gift = gifts.first, gift.time <= bean.keptAt {
                    total += gift.amount
                    gifts = gifts.dropFirst()
                }
                // 同一個編號只拿一次：兩顆撞號時加成不會算兩遍
                let extra = Double(bonus.removeValue(forKey: Tribe.key(of: bean)) ?? 0)
                let reach = TribeReach(from: total, upto: total + gain + extra)
                found.append(TribeShare(bean: bean, reach: reach))
                total = reach.upto
            }
        }
        return found
    }

    /// 這顆跟那塊地疊到的那一段；不到 sourceMin 份的不列（NaN 也過不了這一關）。
    private static func source(_ share: TribeShare, within reach: TribeReach) -> TribeSource? {
        let length = share.reach.overlap(reach)
        guard length >= TribeRule.sourceMin else { return nil }
        return TribeSource(
            key: Tribe.key(of: share.bean),
            time: share.bean.keptAt,
            doing: share.bean.doing,
            minutes: Tribe.minutes(share.bean),
            amount: max(1, TribeRule.whole(length))
        )
    }
}
