import Foundation

/// 物資：每分鐘 1 份；一天的上限跟神力同一套（TribePower.swift）。
/// 這裡算累計幾份，還有最後收下的那顆換到什麼（休息卡與首頁那句話用）。
extension Tribe {
    /// 每個標籤累計換到幾份：神力取整數，加上房子給的（Grove.bonuses）、開包多帶的（SackGain.swift）。
    /// 哪一種物資不在這裡分（Grove.spread）。
    /// sacks 傳 false 不算開包：收下之前試算「這趟會換到幾份」用（那一趟還沒有編號，擲出來的是假的）。
    static func earned(
        _ state: AppState,
        plots: [Int: TribePlot] = [:],
        tree: TreeLog = TreeLog(),
        sacks: Bool = true
    ) -> [String: Int] {
        let trips = Grove.trips(state, sacks: sacks ? Tribe.sacks(state) : SackHauls())
        let land = GroveLand(plots: plots, tree: tree)
        let more = Grove.bonuses(trips, land: land, tree: tree)
        return zip(trips, more).reduce(into: [:]) { sums, pair in
            sums[pair.0.typeId, default: 0] += pair.0.base + pair.0.extra + pair.1
        }
    }

    /// 一顆自己的編號；很舊的資料沒有，用收下時刻補。部落史與 lastGain 用同一個。
    static func key(of bean: Bean) -> String {
        bean.id.isEmpty ? Store.recordId(bean.keptAt) : bean.id
    }

    /// 最後收下的那顆換到什麼。沒有番茄、那個標籤刪掉了都回 nil。
    /// amount 含房子給的與開包多帶的；房子的另外寫在 bonus，開包的在 sack。
    static func lastGain(
        _ state: AppState,
        tally: GroveTally,
        sheet: TribeSheet
    ) -> TribeGain? {
        let beans = sortedBeans(state)
        guard let last = beans.last else { return nil }
        let type = owner(state, last)
        let id = key(of: last)
        guard state.settings.types.contains(where: { $0.id == type.id }),
              let index = tally.trips.lastIndex(where: { $0.key == id && $0.time == last.keptAt })
        else { return nil }
        let trip = tally.trips[index]
        let bonus = tally.more[index]
        let loads = sheet.carry[id] ?? []
        let sure = Grove.spread(trip.base + bonus, typeId: type.id, loads: loads)
        let whole = trip.base + bonus + trip.extra
        let all = Grove.spread(whole, typeId: type.id, loads: loads)
        let main = all.stableSorted { -Double($0.1) }.first?.0
        let sack = tally.sacks.byBean[id]
        return TribeGain(
            key: id,
            time: last.keptAt,
            typeId: type.id,
            goods: main ?? Grove.goods(typeId: type.id),
            tagName: type.name,
            color: type.color,
            minutes: minutes(last),
            amount: whole,
            isFirst: beans.count == 1,
            era: eraReached(beans),
            bonus: bonus,
            sack: sack,
            sure: shares(sure),
            more: shares(all, minus: sure),
            show: sack?.grade == .s ? Grove.lastGift(tally.sacks, tree: sheet.tree) : nil
        )
    }

    /// 照裝的順序；減完是 0 的不列。同一份分配，總數多的那次每一種都不會比較少。
    private static func shares(
        _ all: [(TribeGoods, Int)],
        minus: [(TribeGoods, Int)] = []
    ) -> [GroveShare] {
        all.compactMap { goods, amount in
            let left = amount - (minus.first { $0.0 == goods }?.1 ?? 0)
            return left > 0 ? GroveShare(goods: goods, amount: left) : nil
        }
    }

    /// 最後那顆讓總時數跨過門檻就回到達的時代（一次跨兩個回後面那個）；沒跨過回 nil。
    /// 加的順序跟 eraEvents 一樣，兩邊才不會差一個浮點數的尾巴。
    private static func eraReached(_ beans: [Bean]) -> TribeEra? {
        guard let last = beans.last else { return nil }
        let before = beans.dropLast().reduce(0.0) { $0 + minutes($1) }
        let was = TribeRule.era(minutes: before)
        let reached = TribeRule.era(minutes: before + minutes(last))
        return reached > was ? reached : nil
    }
}

extension Tribe {
    /// 以前多搬回來的物資，從番茄重新算：標籤 → 份數。asked 是每一趟搬得動幾份（番茄編號 → 份數）。
    /// 進那顆自己的標籤，最多跟那顆換到的一樣多：超過每日上限的那顆換到 0，也就搬不到。
    static func hauls(_ state: AppState, asked: [String: Int]) -> [String: Int] {
        var left = asked.filter { $0.value > 0 }
        var found: [String: Int] = [:]
        guard !left.isEmpty else { return found }
        var power: [String: Double] = [:]
        for key in state.days.keys.sorted() {
            let beans = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = minutes(bean)
                let typeId = owner(state, bean).id
                let before = power[typeId] ?? 0
                let after = before + dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                // 同一顆只算一次
                guard let most = left.removeValue(forKey: bean.id) else { continue }
                let gain = max(0, TribeRule.whole(after) - TribeRule.whole(before))
                let amount = min(most, gain)
                guard amount > 0 else { continue }
                found[typeId, default: 0] += amount
            }
        }
        return found
    }
}
