import Foundation

/// 部落史：收下的番茄、到了新時代、蓋好的建築，排成一條一條，新的在前。
extension Tribe {
    /// beans 要照收下時刻排好（sortedBeans）。
    static func history(
        _ state: AppState,
        beans: [Bean],
        builtAt: [String: [Millis]]
    ) -> [TribeEvent] {
        // 最後只留 historyMax 條，番茄只要翻最近那幾顆
        let gifts = beans.suffix(TribeRule.historyMax).map { gift(state, $0) }
        let events = gifts + eraEvents(beans) + builtEvents(state, builtAt)
        // 同一刻的照放進來的順序：時代排在讓它到達的那顆後面，倒過來就在那顆上面
        let sorted = events.stableSorted { $0.time }
        return Array(sorted.reversed().prefix(TribeRule.historyMax))
    }

    private static func gift(_ state: AppState, _ bean: Bean) -> TribeEvent {
        let type = owner(state, bean)
        let made = TribeGift(
            time: bean.keptAt,
            key: bean.id.isEmpty ? Store.recordId(bean.keptAt) : bean.id,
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

    /// 蓋好的每一棟。標籤後來刪掉了也照寫（名字照刪掉時留下的）。
    static func builtEvents(_ state: AppState, _ builtAt: [String: [Millis]]) -> [TribeEvent] {
        builtAt.keys.sorted().flatMap { typeId -> [TribeEvent] in
            let type = Machine.typeOf(state, typeId)
            let times = Array((builtAt[typeId] ?? []).prefix(TribeRule.tiers))
            return times.indices.map { index in
                let raise = TribeRaise(
                    time: times[index],
                    typeId: typeId,
                    god: TribeRule.god(typeId),
                    tagName: type.name,
                    tier: index + 1
                )
                return TribeEvent.built(raise)
            }
        }
    }
}
