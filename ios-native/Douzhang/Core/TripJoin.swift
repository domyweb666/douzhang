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
        next.orders = capped(sheet.orders.filter { isOrder($0.key, $0.value) })
        for (id, raw) in sheet.answers {
            next.answers[id] = settled(raw, ask: id)
        }
        // 時刻不對，那一排就不知道是什麼時候擺的：整排不要
        if let shelfAt = wholeTime(sheet.shelfAt) {
            next.shelfAt = shelfAt
            next.shelf = settled(sheet.shelf)
        }
        return next
    }

    // MARK: 整理

    /// 番茄編號只收 ASCII（自己產的都是）：別的字有「看起來一樣、位元組不一樣」的寫法，
    /// 會讓兩台合出來的檔不一樣。
    private static func isOrder(_ id: String, _ find: String) -> Bool {
        let isKnownId = !id.isEmpty && id.utf8.count <= TripRule.orderIdChars
            && id.utf8.allSatisfy { $0 < 0x80 }
        return isKnownId && TripRule.finds[find] != nil
    }

    /// 只留編號最大的那些。全部裡面排得進前幾名的，在每一份裡也都排得進，所以先截後截都一樣。
    private static func capped(_ orders: [String: String]) -> [String: String] {
        let extra = orders.count - TripRule.ordersMax
        guard extra > 0 else { return orders }
        var next = orders
        let sorted = orders.keys.sorted { SyncJoin.precedes($0, $1) }
        for id in sorted.prefix(extra) {
            next[id] = nil
        }
        return next
    }

    private static func settled(_ answer: TripAnswer, ask: Int) -> TripAnswer? {
        guard let options = TripAsk.question(ask)?.options,
              options.indices.contains(answer.pick),
              let when = wholeTime(answer.at) else { return nil }
        return TripAnswer(pick: answer.pick, at: when)
    }

    private static func settled(_ shelf: [String]) -> [String] {
        var kept: [String] = []
        for id in shelf where TripRule.items[id] != nil && !kept.contains(id) {
            guard kept.count < TripRule.shelfMax else { break }
            kept.append(id)
        }
        return kept
    }

    /// 範圍外的（含 NaN、無限大）回 nil。
    private static func wholeTime(_ value: Millis) -> Millis? {
        Params.cloudTimes.contains(value) ? value.rounded(.down) : nil
    }

    // MARK: 合

    /// 兩份都要先整理過。
    private static func joined(_ left: TripSheet, _ right: TripSheet) -> TripSheet {
        var next = left
        next.orders.merge(right.orders) { SyncJoin.precedes($1, $0) ? $1 : $0 }
        next.answers.merge(right.answers) { isEarlier($1, $0) ? $1 : $0 }
        if isBehind(left, right) {
            next.shelf = right.shelf
            next.shelfAt = right.shelfAt
        }
        return next
    }

    /// 早回答的算數；同一刻取前面那個選項。
    private static func isEarlier(_ one: TripAnswer, _ two: TripAnswer) -> Bool {
        one.at == two.at ? one.pick < two.pick : one.at < two.at
    }

    /// 擺出來的那一排：左邊輸給右邊。晚動的整排贏；同一刻接成字比，小的贏。
    private static func isBehind(_ left: TripSheet, _ right: TripSheet) -> Bool {
        if left.shelfAt != right.shelfAt {
            return left.shelfAt < right.shelfAt
        }
        return SyncJoin.precedes(words(right.shelf), words(left.shelf))
    }

    private static func words(_ shelf: [String]) -> String {
        shelf.joined(separator: ",")
    }
}
