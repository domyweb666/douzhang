import Foundation

/// 遊戲層「神之意志」的規則：時代、每個標籤的物資與地塊、精怪、神諭、部落史。
/// 純函式，只讀不寫；物資與時代全部從收下的番茄重新算，所以同步、匯入、換手機之後自然是對的。
/// 只有「蓋在哪塊地、投了幾份」算不出來，那是 TribeBook 記的。
enum Tribe {
    /// plots 是 TribeBook.plots（已清理過）。trip 要用同一份 plots 先算好（Trip.snapshot）：
    /// 據點、招待花掉的與多搬回來的都在那裡面，沒給的話餘額會比真的多。
    static func snapshot(
        _ state: AppState,
        plots: [Int: TribePlot],
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> TribeSnapshot {
        let beans = sortedBeans(state)
        let total = beans.reduce(0.0) { $0 + minutes($1) }
        let era = TribeRule.era(minutes: total)
        let stocks = TribeLand.stocks(state, plots: plots, trip: trip)
        let land = TribeLand.states(state, plots: plots, stocks: stocks, era: era)
        return TribeSnapshot(
            era: era,
            totalHours: total / TribeRule.minutesPerHour,
            hoursToNextEra: hoursToNext(era, minutes: total),
            hasFire: !beans.isEmpty,
            stocks: stocks,
            plots: land,
            offers: TribeLand.offers(stocks: stocks, plots: plots),
            openRows: TribeRule.openRows(era),
            folk: trip.map { min(TribeRule.folkMax, $0.people) } ?? TribeLand.folk(land),
            lastGain: lastGain(state),
            spirits: spirits(state),
            oracle: oracle(state, now: now),
            history: history(state, beans: beans, plots: plots),
            craftOffers: TribeLand.craftOffers(trip?.made ?? [:], stocks: stocks, plots: plots)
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
