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
    /// 這顆是哪個標籤的：一棟可以有好幾個標籤的趟
    var tagName = ""

    var id: String {
        key
    }
}

/// 一種物資的累計線上的一段 [from, upto)，單位是份。
private struct TribeReach {
    var from: Double
    var upto: Double

    /// 跟另一段疊到多長；沒疊到是 0 或負的。
    func overlap(_ other: TribeReach) -> Double {
        min(upto, other.upto) - max(from, other.from)
    }
}

/// 累計線上不是番茄的一筆：哪一刻、幾份。花掉的那一邊是地塊（plot 有值）與換出去的，
/// 進來的那一邊是換進來的。
private struct TribeLump {
    var time: Double
    var amount: Double
    var plot: Int?
}

/// 點房子看是哪幾顆番茄蓋的。同一種物資不分彼此，地塊只記付了幾份，
/// 所以一種一條線、用先進先出推回去：番茄照收下的先後各佔一段（Grove.spread 分到那一種的），
/// 地塊照動工的先後各佔一段，疊到的就是。兩種物資蓋的兩條線各推一次，同一顆加起來。
/// 純函式，只讀不寫。拆掉一塊地之後，別塊的來源會往前遞補，這是預期的。
/// 以前點亮節點付的不算花掉（已經退回）；換進來的、以前地圖搬回來的在進來的那一邊佔一段空的。
/// 對不準的時候寧可少列：空的那一段排得早，地塊只會對到比較早的趟，不會對到蓋好之後才收的。
extension TribeLand {
    /// 第 plot 塊地是哪幾顆番茄蓋的：新的在前。空地、對不到回空的。
    /// sheet、hauled 要跟倉庫用同一份（TribeBook.sheet、TribeBook.hauled）。
    static func sources(
        _ state: AppState,
        sheet: TribeSheet,
        at plot: Int,
        hauled: [String: Int] = [:]
    ) -> [TribeSource] {
        guard let target = sheet.plots[plot] else { return [] }
        let tally = GroveTally(state, sheet: sheet, hauled: hauled)
        var used = [Double](repeating: 0, count: tally.trips.count)
        for (goods, amount) in Grove.paid(target) where amount > 0 {
            guard let reach = span(of: plot, goods: goods, in: sheet) else { continue }
            let shares = shares(tally, sheet: sheet, goods: goods, hauled: hauled)
            for (index, share) in shares.enumerated() {
                used[index] += max(0, share.overlap(reach))
            }
        }
        // 先後跟 Grove.trips 一樣
        let beans = state.days.keys.sorted().flatMap { key in
            (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
        }
        let found = zip(beans, used).compactMap { source(state, $0, used: $1) }
        // 回傳要照收下的時刻：同一刻的，後收的在前
        return Array(found.stableSorted { $0.time }.reversed())
    }

    /// 這塊地在這種物資的線上佔哪一段：照動工時刻排，一樣就照 index，換出去的排在同一刻的地塊後面。
    private static func span(
        of plot: Int,
        goods: TribeGoods,
        in sheet: TribeSheet
    ) -> TribeReach? {
        var lumps = sheet.plots.keys.sorted().compactMap { index -> TribeLump? in
            guard let one = sheet.plots[index], let amount = Grove.paid(one)[goods],
                  amount > 0 else { return nil }
            let time = one.startedAt.isFinite ? one.startedAt : 0
            return TribeLump(time: time, amount: Double(amount), plot: index)
        }
        lumps += swaps(sheet.tree) { $0 == goods && $1 != goods ? $2.gave : 0 }
        var from = 0.0
        for lump in lumps.stableSorted(by: { $0.time }) {
            if lump.plot == plot {
                return TribeReach(from: from, upto: from + lump.amount)
            }
            from += lump.amount
        }
        return nil
    }

    /// 換物資的每一筆，照那一刻由早到晚。鍵是整毫秒；讀不出來的當 0（排最前面，是少列的那一邊）。
    private static func swaps(
        _ tree: TreeLog,
        amount: (TribeGoods, TribeGoods, TreeSwap) -> Int
    ) -> [TribeLump] {
        tree.swaps.keys.sorted().compactMap { text -> TribeLump? in
            guard let swap = tree.swaps[text] else { return nil }
            let count = amount(Grove.goods(word: swap.from), Grove.goods(word: swap.into), swap)
            guard count > 0 else { return nil }
            let time = Double(text).flatMap { $0.isFinite ? $0 : nil } ?? 0
            return TribeLump(time: time, amount: Double(count), plot: nil)
        }.stableSorted { $0.time }
    }

    /// 每一趟在這種物資的線上佔哪一段，跟 tally.trips 一樣的順序。
    /// 以前地圖搬回來的不知道是哪一刻，整段空在最前面；換進來的空在之後收下的第一趟前面。
    private static func shares(
        _ tally: GroveTally,
        sheet: TribeSheet,
        goods: TribeGoods,
        hauled: [String: Int]
    ) -> [TribeReach] {
        var gifts = swaps(sheet.tree) { $0 != goods && $1 == goods ? $2.got : 0 }[...]
        var total = hauled.reduce(0.0) { sum, pair in
            sum + (Grove.goods(typeId: pair.key) == goods ? Double(max(0, pair.value)) : 0)
        }
        return zip(tally.trips, tally.more).map { trip, bonus in
            while let gift = gifts.first, gift.time <= trip.time {
                total += gift.amount
                gifts = gifts.dropFirst()
            }
            let parts = Grove.spread(
                trip.base + trip.extra + bonus,
                typeId: trip.typeId,
                loads: sheet.carry[trip.key] ?? []
            )
            let from = total
            total += Double(parts.first { $0.0 == goods }?.1 ?? 0)
            return TribeReach(from: from, upto: total)
        }
    }

    /// 用在那塊地上不到 sourceMin 份的不列。
    private static func source(_ state: AppState, _ bean: Bean, used: Double) -> TribeSource? {
        guard used >= TribeRule.sourceMin else { return nil }
        return TribeSource(
            key: Tribe.key(of: bean),
            time: bean.keptAt,
            doing: bean.doing,
            minutes: Tribe.minutes(bean),
            amount: max(1, TribeRule.whole(used)),
            tagName: Tribe.owner(state, bean).name
        )
    }
}
