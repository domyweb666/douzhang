import Foundation

/// 遊戲層「神之意志」的規則：時代、每條線的神力與建築、精怪、神諭、部落史。
/// 純函式，只讀不寫；全部從收下的番茄重新算，所以同步、匯入、換手機之後自然是對的。
enum Tribe {
    /// built＝每條線蓋了幾棟、builtAt＝每一棟蓋好的時刻（都是 TribeBook 記的）。
    static func snapshot(
        _ state: AppState,
        built: [String: Int],
        builtAt: [String: [Millis]] = [:],
        now: Millis
    ) -> TribeSnapshot {
        let beans = sortedBeans(state)
        let total = beans.reduce(0.0) { $0 + minutes($1) }
        let era = TribeRule.era(minutes: total)
        let power = powerByType(state)
        return TribeSnapshot(
            era: era,
            totalHours: total / TribeRule.minutesPerHour,
            hoursToNextEra: hoursToNext(era, minutes: total),
            lines: lines(state, power: power, built: built, era: era),
            spirits: spirits(state),
            oracle: oracle(state, now: now),
            history: history(state, beans: beans, builtAt: builtAt)
        )
    }

    /// 一顆的分鐘：長度加延長，跟分析頁算專注時數同一個算法（Stats.stats、Receipt.daySum）。
    static func minutes(_ bean: Bean) -> Double {
        bean.len + bean.flow
    }

    /// 這顆記在哪個標籤上：跟番茄架、分析同一條規則（刪掉的標籤自己一份，不併進別的）。
    static func owner(_ state: AppState, _ bean: Bean) -> TagType {
        Machine.typeOf(state, bean.typeId)
    }

    /// 全部收下的番茄，照收下時刻排。先照日期鍵翻，時刻一樣的幾顆每次先後才相同。
    static func sortedBeans(_ state: AppState) -> [Bean] {
        let all = state.days.keys.sorted().flatMap { state.days[$0]?.beans ?? [] }
        return all.stableSorted { $0.keptAt }
    }

    /// 離下一個時代還差幾小時；已經是最後一個回 nil。
    static func hoursToNext(_ era: TribeEra, minutes: Double) -> Double? {
        guard let next = era.next else { return nil }
        return max(0, TribeRule.eraMinutes(next) - minutes) / TribeRule.minutesPerHour
    }

    // MARK: 每條線

    /// 只列現在設定裡有的標籤，照設定的順序。
    static func lines(
        _ state: AppState,
        power: [String: Double],
        built: [String: Int],
        era: TribeEra
    ) -> [TribeLine] {
        state.settings.types.map { type in
            let have = power[type.id] ?? 0
            let done = min(max(built[type.id] ?? 0, 0), TribeRule.tiers)
            return TribeLine(
                id: type.id,
                god: TribeRule.god(type.id),
                tagName: type.name,
                color: type.color,
                power: have,
                built: done,
                next: next(power: have, built: done, era: era)
            )
        }
    }

    /// 下一棟現在怎樣。神力不夠先講神力；神力夠了、時代還沒到才講等時代。
    static func next(power: Double, built: Int, era: TribeEra) -> TribeNext {
        guard built < TribeRule.tiers else { return .done }
        let cost = TribeRule.buildCosts[built]
        if power < cost {
            return .needPower(cost - power)
        }
        // 第 n 棟要第 n 個時代：已經蓋了幾棟，剛好就是那個時代的編號
        if let needed = TribeEra(rawValue: built), needed > era {
            return .needEra(needed)
        }
        return .canBuild
    }

    // MARK: 精怪

    /// 收下的番茄裡記過念頭、記過有人找的各幾顆；一天每種最多算 spiritPerDay 次。作廢的不算。
    static func spirits(_ state: AppState) -> [TribeSpirit] {
        var notes = 0
        var pings = 0
        for day in state.days.values {
            let noted = day.beans.filter { !$0.notes.isEmpty }.count
            let pinged = day.beans.filter { !$0.pings.isEmpty }.count
            notes += min(TribeRule.spiritPerDay, noted)
            pings += min(TribeRule.spiritPerDay, pinged)
        }
        return [spirit(.chatter, times: notes), spirit(.knocker, times: pings)]
    }

    private static func spirit(_ kind: TribeSpiritKind, times: Int) -> TribeSpirit {
        let need = TribeRule.spiritNeed
        return TribeSpirit(kind: kind, count: min(times, need), need: need, learned: times >= need)
    }
}
