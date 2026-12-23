import Foundation

/// 物資：每分鐘 1 份，進那顆的標籤的倉庫；一天的上限跟神力同一套（TribePower.swift）。
/// 這裡算累計幾份，還有最後收下的那顆換到什麼（休息卡與首頁那句話用）。
extension Tribe {
    /// 每個標籤累計幾份：神力取整數，加上技術多給的（TreeGain.swift）。
    static func earned(_ state: AppState, tree: TreeLog = TreeLog()) -> [String: Int] {
        let base = powerByType(state).mapValues { TribeRule.whole($0) }
        return base.merging(bonus(state, tree: tree).byType) { $0 + $1 }
    }

    /// 一顆自己的編號；很舊的資料沒有，用收下時刻補。部落史與 lastGain 用同一個。
    static func key(of bean: Bean) -> String {
        bean.id.isEmpty ? Store.recordId(bean.keptAt) : bean.id
    }

    /// 最後收下的那顆換到什麼。沒有番茄、那個標籤刪掉了都回 nil。
    /// amount 含技術多給的，另外寫在 bonus：休息卡才講得出「多的幾份是技術給的」。
    static func lastGain(_ state: AppState, tree: TreeLog = TreeLog()) -> TribeGain? {
        let beans = sortedBeans(state)
        guard let last = beans.last else { return nil }
        let type = owner(state, last)
        guard state.settings.types.contains(where: { $0.id == type.id }) else { return nil }
        // 取整數要在累計上取：一顆 0.5 份不能每次都被捨掉
        let after = powerByType(state)[type.id] ?? 0
        let before = after - dayPower(used: usedBefore(state, last), add: minutes(last))
        let extra = bonus(state, tree: tree).byBean[key(of: last)] ?? 0
        return TribeGain(
            key: key(of: last),
            time: last.keptAt,
            typeId: type.id,
            goods: TribeRule.goods(TribeRule.god(type.id)),
            tagName: type.name,
            color: type.color,
            minutes: minutes(last),
            amount: max(0, TribeRule.whole(after) - TribeRule.whole(before)) + extra,
            isFirst: beans.count == 1,
            era: eraReached(beans),
            bonus: extra
        )
    }

    /// 同一天排在這顆前面的一共幾分鐘（照收下時刻，跟 powerByType 同一個排法）。
    private static func usedBefore(_ state: AppState, _ bean: Bean) -> Double {
        for key in state.days.keys.sorted().reversed() {
            let day = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            guard let index = day.lastIndex(of: bean) else { continue }
            return day.prefix(index).reduce(0.0) { $0 + minutes($1) }
        }
        return 0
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

/// 多搬回來的物資，都是從番茄重新算的。
struct TribeHauls: Equatable {
    /// 標籤 → 份數，給倉庫算餘額
    var byType: [String: Int] = [:]
    /// 番茄編號 → 份數
    var byBean: [String: Int] = [:]
}

extension Tribe {
    /// asked 是每一趟搬得動幾份（番茄編號 → 份數）。進那顆自己的標籤，最多跟那顆換到的一樣多：
    /// 超過每日上限的那顆換到 0，也就搬不到，刷短顆沒有好處。
    static func hauls(_ state: AppState, asked: [String: Int]) -> TribeHauls {
        var left = asked.filter { $0.value > 0 }
        var found = TribeHauls()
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
                found.byBean[bean.id] = amount
                found.byType[typeId, default: 0] += amount
            }
        }
        return found
    }
}
