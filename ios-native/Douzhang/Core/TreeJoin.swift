import Foundation

/// 幾台的樹合成一份。純函式，不看先後：每一份先各自整理過才比，
/// 節點與換物資的紀錄都是取聯集，同一個鍵兩邊不同就各挑固定的一筆，
/// 所以誰先合、分幾次合、合幾遍都一樣。匯入備份也走這裡。
enum TreeJoin {
    /// 本機那份跟別台的每一份合起來。沒有別台就只是整理一次。
    static func merged(_ local: TreeLog, _ remotes: [TreeLog]) -> TreeLog {
        var next = settled(local)
        for remote in remotes {
            next = joined(next, settled(remote))
        }
        return settled(next)
    }

    /// 整理成可以存、可以傳的樣子：時刻取整毫秒、夾上限。一筆不對只丟那一筆。
    static func settled(_ log: TreeLog) -> TreeLog {
        var nodes: [String: TreeBuy] = [:]
        for (text, raw) in log.nodes where isKey(text) {
            nodes[text] = settled(raw, key: TreeKey(text))
        }
        let swaps = log.swaps.filter { isSound($0.value) && stamp($0.key) != nil }
        return TreeLog(
            // 多的丟最新的：舊的丟了，前面學過的蓋法會不見
            nodes: capped(nodes, to: TreeRule.nodesMax) { one, two in
                let first = nodes[one]?.time ?? 0
                let second = nodes[two]?.time ?? 0
                return first == second ? SyncJoin.precedes(two, one) : first > second
            },
            swaps: capped(swaps, to: TreeRule.swapsMax) { one, two in
                (stamp(one) ?? 0) > (stamp(two) ?? 0)
            }
        )
    }

    /// 兩份都要先整理過。
    static func joined(_ left: TreeLog, _ right: TreeLog) -> TreeLog {
        var next = left
        next.nodes.merge(right.nodes) { isEarlier($1, $0) ? $1 : $0 }
        next.swaps.merge(right.swaps) { isSmaller($1, $0) ? $1 : $0 }
        return next
    }

    // MARK: 整理

    /// 不認得的鍵是比自己新的版本點的：留著不丟，但太長的不收。
    private static func isKey(_ text: String) -> Bool {
        !text.isEmpty && text.count <= TreeRule.keyChars
    }

    /// 付的明細寫壞了、時刻不在範圍內：整筆不收。
    /// 認得的那一顆付的比原價還多就當沒花（照算點過）：物資不能憑空少。
    private static func settled(_ buy: TreeBuy, key: TreeKey?) -> TreeBuy? {
        guard let when = wholeTime(buy.time), TribePurse.isSound(buy.parts) else { return nil }
        var next = TreeBuy(parts: buy.parts.filter { $0.value > 0 }, time: when)
        if let key, let cost = TreeRule.cost(key), next.parts.values.reduce(0, +) > cost {
            next.parts = [:]
        }
        return next
    }

    /// 換物資的一筆：兩種要不一樣、編號長度要對、拿的份數在範圍內、給的剛好是拿的幾倍。
    private static func isSound(_ swap: TreeSwap) -> Bool {
        swap.from != swap.into && TreeRule.isTypeId(swap.from) && TreeRule.isTypeId(swap.into)
            && TreeRule.swapGot.contains(swap.got) && swap.gave == swap.got * TreeRule.swapRate
    }

    /// 換物資的鍵：整毫秒的平常寫法（"007"、"+5" 不收），而且在收的時刻範圍內。
    private static func stamp(_ text: String) -> Int? {
        guard let value = Int(text), String(value) == text,
              Params.cloudTimes.contains(Double(value)) else { return nil }
        return value
    }

    /// 範圍外的（含 NaN、無限大）回 nil。
    private static func wholeTime(_ value: Millis) -> Millis? {
        Params.cloudTimes.contains(value) ? value.rounded(.down) : nil
    }

    /// 超過的照 dropsFirst 排，丟前面那些。
    /// 全部裡面排得進前幾名的，在每一份裡也都排得進，所以先截後截都一樣。
    private static func capped<Value>(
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

    // MARK: 合

    /// 同一顆兩台各點一次：早的贏，一樣早照付的明細的字比、小的贏。另一台付的自動回來。
    private static func isEarlier(_ one: TreeBuy, _ two: TreeBuy) -> Bool {
        if one.time != two.time {
            return one.time < two.time
        }
        let mine = TribePurse.words(one.parts)
        return one != two && SyncJoin.precedes(mine, TribePurse.words(two.parts))
    }

    /// 同一毫秒兩台各換一筆（幾乎不會）：留字小的那一筆，另一筆給的拿的都不算，物資沒少。
    private static func isSmaller(_ one: TreeSwap, _ two: TreeSwap) -> Bool {
        one != two && SyncJoin.precedes(words(one), words(two))
    }

    private static func words(_ swap: TreeSwap) -> [String] {
        [swap.from, swap.into, String(swap.gave), String(swap.got)]
    }
}
