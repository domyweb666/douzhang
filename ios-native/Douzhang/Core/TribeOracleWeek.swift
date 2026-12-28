import Foundation

/// 每週神諭：上一個完整的週（週一到週日）專注多久、最常在哪個時段、哪個標籤最多。只陳述，不比較。
extension Tribe {
    /// 那一週沒有任何番茄就沒有神諭。哪一週看番茄歸在 days 的哪一格。
    /// 那一週收下的不到 TribeRule.oracleDetailBeans 趟：只有專注多久，時段與標籤都是 nil（M13 的門檻）。
    static func oracle(_ state: AppState, now: Millis) -> TribeOracle? {
        let thisWeek = DayKeys.weekStart(Store.dayKey(now))
        return oracle(state, weekKey: DayKeys.shiftWeek(thisWeek, weeks: -1))
    }

    /// 指定那一週的（weekKey 是那週的週一）：週報往回翻也是同一個算法。
    static func oracle(_ state: AppState, weekKey: String) -> TribeOracle? {
        let all = DayKeys.weekDays(weekKey).flatMap { state.days[$0]?.beans ?? [] }
        let beans = all.stableSorted { $0.keptAt }
        guard !beans.isEmpty else { return nil }
        let total = beans.reduce(0.0) { $0 + minutes($1) }
        guard beans.count >= TribeRule.oracleDetailBeans else {
            return TribeOracle(weekKey: weekKey, minutes: total)
        }
        let types = beans.map { owner(state, $0) }
        let byPart = beans.map { (key: TribeRule.part(hour: startHour($0)), minutes: minutes($0)) }
        let byTag = beans.indices.map { (key: types[$0].id, minutes: minutes(beans[$0])) }
        let topId = top(byTag)
        let topType = types.first { $0.id == topId }
        return TribeOracle(
            weekKey: weekKey,
            minutes: total,
            bestPart: top(byPart),
            topGod: topType.map { TribeRule.god($0.id) },
            topTagName: topType?.name
        )
    }

    /// 這顆幾點開始的（照開始時的時區；沒存時區照手機現在的）。
    /// 很舊的資料沒有開始時刻，用收下時刻倒推長度（跟番茄架的時間軸同一個算法）。
    static func startHour(_ bean: Bean) -> Int {
        let start = bean.start ?? bean.keptAt - bean.len * Params.msPerMinute
        var calendar = Store.localCalendar()
        let zone = bean.zone.flatMap { TimeZone(identifier: $0) }
        if let zone {
            calendar.timeZone = zone
        }
        return calendar.component(.hour, from: Store.date(start))
    }

    /// 分鐘加起來最多的那個；一樣多的取先出現的。
    static func top<Key: Hashable>(_ pairs: [(key: Key, minutes: Double)]) -> Key? {
        var sums: [Key: Double] = [:]
        var order: [Key] = []
        for pair in pairs {
            if sums[pair.key] == nil {
                order.append(pair.key)
            }
            sums[pair.key, default: 0] += pair.minutes
        }
        var best: Key?
        var most = -1.0
        for key in order {
            let sum = sums[key] ?? 0
            if sum > most {
                best = key
                most = sum
            }
        }
        return best
    }
}
