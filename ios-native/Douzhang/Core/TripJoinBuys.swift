import Foundation

/// 花掉物資的紀錄怎麼整理、怎麼合。
extension TripJoin {
    /// 一筆不對只丟那一筆。不認得的鍵是比自己新的版本買的，留著不丟、也不算。
    static func settled(_ buys: [String: TripBuy]) -> [String: TripBuy] {
        var next: [String: TripBuy] = [:]
        for (text, raw) in buys where isId(text) {
            next[text] = settled(raw, key: TripBuyKey(text))
        }
        // 多的丟最新的：舊的丟了，蓋好的據點會不見
        return capped(next, to: TripRule.buysMax) { one, two in
            let first = next[one]?.time ?? 0
            let second = next[two]?.time ?? 0
            return first == second ? SyncJoin.precedes(two, one) : first > second
        }
    }

    private static func settled(_ buy: TripBuy, key: TripBuyKey?) -> TripBuy? {
        guard let when = wholeTime(buy.time), TribePurse.isSound(buy.parts),
              buy.spot?.isInReach ?? true else { return nil }
        var next = TripBuy(parts: buy.parts, time: when, spot: buy.spot)
        switch key {
        case .guest:
            // 不知道東西在哪，那 80 份就白花了：整筆不算，物資回來
            return next.spot == nil ? nil : next
        case .camp, .food:
            next.spot = nil
            return next
        case nil:
            return next
        }
    }

    /// 同一樣兩台各買一次：早的贏，一樣早字串小的贏。另一台的物資自動回來。
    static func isEarlier(_ one: TripBuy, _ two: TripBuy) -> Bool {
        if one.time != two.time {
            return one.time < two.time
        }
        return one != two && SyncJoin.precedes(words(one), words(two))
    }

    private static func words(_ buy: TripBuy) -> [String] {
        [buy.spot?.text ?? ""] + TribePurse.words(buy.parts)
    }
}
