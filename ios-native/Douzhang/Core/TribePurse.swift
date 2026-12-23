import Foundation

/// 任何標籤都收的花費（據點、新建築、招待、乾糧）怎麼扣，與存檔裡那份明細收不收。
enum TribePurse {
    /// 從剩最多的那種開始扣，一樣多照設定裡標籤的順序。不夠回 nil，什麼都不扣。
    static func pay(_ cost: Int, from stocks: [TribeStock]) -> [String: Int]? {
        var left = cost
        var parts: [String: Int] = [:]
        for stock in stocks.stableSorted(by: { -Double($0.balance) }) where left > 0 {
            let part = min(left, stock.balance)
            guard part > 0 else { break }
            parts[stock.id, default: 0] += part
            left -= part
        }
        return left > 0 ? nil : parts
    }

    /// 全部標籤加起來還有幾份。
    static func total(_ stocks: [TribeStock]) -> Int {
        stocks.reduce(0) { $0 + $1.balance }
    }

    static func isSound(_ parts: [String: Int]) -> Bool {
        parts.count <= Params.cloudPartsMost && parts.allSatisfy { typeId, amount in
            !typeId.isEmpty && typeId.count <= Params.cloudTribeIdChars
                && Params.cloudPart.contains(amount)
        }
    }

    /// 從檔案讀。有一項不對回 nil。
    static func read(_ value: Any?) -> [String: Int]? {
        guard let object = JSONRead.object(value) else { return nil }
        var parts: [String: Int] = [:]
        for (typeId, raw) in object {
            guard let amount = JSONRead.int(raw) else { return nil }
            parts[typeId] = amount
        }
        return isSound(parts) ? parts : nil
    }

    /// 比大小用的字，照標籤編號排。
    static func words(_ parts: [String: Int]) -> [String] {
        parts.keys.sorted { SyncJoin.precedes($0, $1) }.map { "\($0):\(parts[$0] ?? 0)" }
    }
}
