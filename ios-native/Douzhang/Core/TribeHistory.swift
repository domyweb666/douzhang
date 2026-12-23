import Foundation

/// 部落史：收下的番茄、到了新時代、蓋好的東西，排成一條一條，新的在前。
extension Tribe {
    /// beans 要照收下時刻排好（sortedBeans）。
    static func history(
        _ state: AppState,
        beans: [Bean],
        plots: [Int: TribePlot]
    ) -> [TribeEvent] {
        // 最後只留 historyMax 條，番茄只要翻最近那幾顆
        let gifts = beans.suffix(TribeRule.historyMax).map { gift(state, $0) }
        let events = gifts + eraEvents(beans) + builtEvents(state, plots)
        // 同一刻的照放進來的順序：時代排在讓它到達的那顆後面，倒過來就在那顆上面
        let sorted = events.stableSorted { $0.time }
        return Array(sorted.reversed().prefix(TribeRule.historyMax))
    }

    private static func gift(_ state: AppState, _ bean: Bean) -> TribeEvent {
        let type = owner(state, bean)
        let made = TribeGift(
            time: bean.keptAt,
            key: key(of: bean),
            typeId: type.id,
            god: TribeRule.god(type.id),
            tagName: type.name,
            minutes: minutes(bean),
            doing: bean.doing
        )
        return .bean(made)
    }

    /// 哪一顆讓總時數跨過門檻，就用那顆收下的時刻。石器是一開始就有的，不寫。
    static func eraEvents(_ beans: [Bean]) -> [TribeEvent] {
        var events: [TribeEvent] = []
        var total = 0.0
        var era = TribeEra.stone
        for bean in beans {
            total += minutes(bean)
            let reached = TribeRule.era(minutes: total)
            guard reached > era else { continue }
            // 匯入很長的一顆可能一次跨過兩個門檻：兩個都寫
            let passed = TribeEra.allCases.filter { $0 > era && $0 <= reached }
            events += passed.map { TribeEvent.era($0, time: bean.keptAt) }
            era = reached
        }
        return events
    }

    /// 地上蓋好的每一樣，時刻是付滿那一刻；還在蓋的不寫，拆掉就沒有那一條。
    /// 標籤後來刪掉了也照寫（名字照刪掉時留下的）。照地塊的順序翻，同一刻的先後才固定。
    static func builtEvents(_ state: AppState, _ plots: [Int: TribePlot]) -> [TribeEvent] {
        plots.keys.sorted().compactMap { index -> TribeEvent? in
            guard let plot = plots[index], let time = plot.doneAt else { return nil }
            let raise = TribeRaise(
                time: time,
                typeId: plot.typeId,
                god: TribeRule.god(plot.typeId),
                // 建築不屬於哪個標籤，別寫成「已刪除的標籤」
                tagName: CraftKind.isCraft(typeId: plot.typeId)
                    ? "" : Machine.typeOf(state, plot.typeId).name,
                tier: plot.tier,
                plot: index
            )
            return .built(raise)
        }
    }
}
