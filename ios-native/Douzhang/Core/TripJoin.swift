import Foundation

/// 幾台的出門紀錄合成一份。純函式，不看先後：每一份先各自整理過才比，
/// 比的每一條都是取最小或最大，所以誰先合、分幾次合、合幾遍都一樣。匯入備份也走這裡。
enum TripJoin {
    /// 本機那份跟別台的每一份合起來。沒有別台就只是整理一次。
    static func merged(_ local: TripSheet, _ remotes: [TripSheet]) -> TripSheet {
        var next = settled(local)
        for remote in remotes {
            next = joined(next, settled(remote))
        }
        return settled(next)
    }

    /// 整理成可以存、可以傳的樣子：不認得的丟掉、時刻取整毫秒、夾上限。一筆不對只丟那一筆。
    static func settled(_ sheet: TripSheet) -> TripSheet {
        var next = TripSheet()
        if let land = sheet.land, let when = wholeTime(land.time) {
            next.land = LandSeed(seed: land.seed, time: when)
        }
        let orders = sheet.orders.filter { isId($0.key) && isOrder($0.value) }
        // 先丟只搬東西的，再丟最舊的：走過格子的丟了，地圖會蓋回霧
        next.orders = capped(orders, to: TripRule.ordersMax) { one, two in
            let first = orders[one]?.legs.isEmpty ?? true
            let second = orders[two]?.legs.isEmpty ?? true
            return first == second ? SyncJoin.precedes(one, two) : first
        }
        for (id, raw) in sheet.answers {
            next.answers[id] = settled(raw, ask: id)
        }
        for (id, time) in sheet.mixes where isId(id) {
            next.mixes[id] = wholeTime(time)
        }
        next.mixes = capped(next.mixes, to: TripRule.mixesMax) { SyncJoin.precedes($0, $1) }
        next.buys = settled(sheet.buys)
        return next
    }

    // MARK: 整理

    /// 番茄編號、配方編號只收 ASCII（自己產的都是）：別的字有「看起來一樣、位元組不一樣」的寫法，
    /// 會讓兩台合出來的檔不一樣。不認得的配方是比自己新的版本湊的，留著不丟。
    static func isId(_ id: String) -> Bool {
        !id.isEmpty && id.utf8.count <= TripRule.orderIdChars && id.utf8.allSatisfy { $0 < 0x80 }
    }

    /// 步數、一步幾格、座標、抽到的都要對。還沒做的地區留著：那是比自己新的版本走出去的。
    private static func isOrder(_ order: TripOrder) -> Bool {
        let isWalkable = order.legs.count <= LandRule.legsMax
            && order.legs.allSatisfy { leg in
                (1 ... LandRule.legSpots).contains(leg.count) && leg.allSatisfy(\.isInReach)
            }
        // 沒有要走的那種只搬東西，不會抽到什麼
        let isPlain = order.gift == nil && order.team == nil
        return isWalkable && (isPlain || !order.legs.isEmpty)
            && (0 ... CrewRule.haulMax).contains(order.haul)
            && order.team?.isInReach ?? true
            && order.gift.map { TripFind.numbers.contains($0.number) } ?? true
    }

    /// 超過的照 dropsFirst 排，丟前面那些。
    /// 全部裡面排得進前幾名的，在每一份裡也都排得進，所以先截後截都一樣。
    static func capped<Value>(
        _ all: [String: Value],
        to most: Int,
        dropsFirst: (String, String) -> Bool
    ) -> [String: Value] {
        let extra = all.count - most
        guard extra > 0 else { return all }
        var next = all
        for id in all.keys.sorted(by: dropsFirst).prefix(extra) {
            next[id] = nil
        }
        return next
    }

    private static func settled(_ answer: TripAnswer, ask: Int) -> TripAnswer? {
        guard let options = TripAsk.question(ask)?.options,
              options.indices.contains(answer.pick),
              let when = wholeTime(answer.time) else { return nil }
        return TripAnswer(pick: answer.pick, time: when)
    }

    /// 範圍外的（含 NaN、無限大）回 nil。
    static func wholeTime(_ value: Millis) -> Millis? {
        Params.cloudTimes.contains(value) ? value.rounded(.down) : nil
    }

    // MARK: 合

    /// 兩份都要先整理過。
    private static func joined(_ left: TripSheet, _ right: TripSheet) -> TripSheet {
        var next = left
        next.land = earlier(left.land, right.land)
        next.orders.merge(right.orders) { isSmaller($1, $0) ? $1 : $0 }
        next.answers.merge(right.answers) { isEarlier($1, $0) ? $1 : $0 }
        next.mixes.merge(right.mixes) { min($0, $1) }
        next.buys.merge(right.buys) { isEarlier($1, $0) ? $1 : $0 }
        return next
    }

    /// 早回答的算數；同一刻取前面那個選項。
    private static func isEarlier(_ one: TripAnswer, _ two: TripAnswer) -> Bool {
        one.time == two.time ? one.pick < two.pick : one.time < two.time
    }

    /// 先出門的那張地圖贏；同一刻種子小的贏。
    private static func earlier(_ left: LandSeed?, _ right: LandSeed?) -> LandSeed? {
        guard let left, let right else { return left ?? right }
        if left.time == right.time {
            return left.seed <= right.seed ? left : right
        }
        return left.time < right.time ? left : right
    }

    /// 同一趟兩邊不同：寫成字比，小的贏。一樣的（幾乎都是）不用寫成字。
    private static func isSmaller(_ one: TripOrder, _ two: TripOrder) -> Bool {
        one != two && SyncJoin.precedes(TripWire.text(one), TripWire.text(two))
    }
}
