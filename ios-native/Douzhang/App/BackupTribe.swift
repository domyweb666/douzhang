import Foundation

/// 備份檔裡部落的那一欄：頂層多一個 "tribe": { "v": 1, "plots": { … } }。純函式。
/// 自動備份寫的是狀態檔的原文，所以用「插一段字」的，不重新編碼：原文一個字都不改。
/// 舊版 app 不認得這一欄，匯入時照舊只讀番茄。
enum BackupTribe {
    static let key = "tribe"

    /// 在原文最後一個 } 前插入 ,"tribe":{…}。地上是空的不插。
    /// 任何一步不對就回原文：原文不是物件、是空物件、已經有這一欄、插完解析出來跟原本的不一樣。
    static func spliced(_ text: String, plots: [Int: TribePlot]) -> String {
        guard !plots.isEmpty, let before = parsed(text), !before.isEmpty, before[key] == nil,
              let end = text.lastIndex(of: "}"),
              let piece = TribeWire.json(TribeWire.object(plots: plots)) else { return text }
        var next = text
        next.insert(contentsOf: ",\"\(key)\":\(piece)", at: end)
        // 插壞了的備份等於沒有備份：再解析一次，番茄那邊要一模一樣、地塊要讀得回同一份
        guard var after = parsed(next) else { return text }
        let hasPlots = TribeWire.plots(after[key]) == TribeLand.clean(plots)
        after[key] = nil
        return hasPlots && NSDictionary(dictionary: after).isEqual(to: before) ? next : text
    }

    /// 匯入檔裡的地塊。沒有這一欄、讀不懂、版本比自己新、清理完是空的都回 nil。
    static func plots(in text: String) -> [Int: TribePlot]? {
        guard let found = TribeWire.plots(parsed(text)?[key]), !found.isEmpty else { return nil }
        return found
    }

    private static func parsed(_ text: String) -> JSONObject? {
        (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? JSONObject
    }
}
