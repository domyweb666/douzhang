import Foundation

/// 備份檔裡部落的那一欄：頂層多一個 "tribe": { "v": 4, "plots": { … }, "nodes": { … }, "swaps": { … },
/// "carry": { … }, "pin": { … } }，後四欄有東西才寫。
/// 純函式。
/// 自動備份寫的是狀態檔的原文，所以用「插一段字」的，不重新編碼：原文一個字都不改。
/// 舊版 app 不認得這一欄，匯入時照舊只讀番茄。
enum BackupTribe {
    static let key = "tribe"

    /// 在原文最後一個 } 前插入 ,"tribe":{…}。什麼都沒有才不插：沒蓋東西但點過節點、收過一趟的也要帶。
    /// 任何一步不對就回原文：原文不是物件、是空物件、已經有這一欄、插完解析出來跟原本的不一樣。
    static func spliced(_ text: String, sheet: TribeSheet) -> String {
        // 手機上動工、蓋好的時刻帶小數，寫出去的是整毫秒：先取整再比，不然會以為插壞了、整欄不帶
        var wanted = TribeSheet(plots: GroveItem.clean(sheet.plots), tree: TreeJoin.settled(sheet.tree), carry: sheet.carry, pin: GroveCarry.settled(sheet.pin))
        // 每塊地最後動的時刻不進備份（匯入那一刻全部重新蓋），所以不比
        wanted.marks = [:]
        guard !wanted.isEmpty, let before = parsed(text), !before.isEmpty, before[key] == nil,
              let end = text.lastIndex(of: "}"),
              let piece = TribeWire.json(TribeWire.object(wanted)) else { return text }
        var next = text
        next.insert(contentsOf: ",\"\(key)\":\(piece)", at: end)
        // 插壞了的備份等於沒有備份：再解析一次，番茄那邊要一模一樣、擺法每一欄要讀得回同一份
        guard var after = parsed(next) else { return text }
        let isSame = TribeWire.backup(after[key]) == wanted
        after[key] = nil
        return isSame && NSDictionary(dictionary: after).isEqual(to: before) ? next : text
    }

    /// 只帶地塊的舊寫法：樹的狀態不會進備份，新的程式一律用上面那個。
    static func spliced(_ text: String, plots: [Int: TribePlot]) -> String {
        spliced(text, sheet: TribeSheet(plots: plots))
    }

    /// 匯入檔裡的擺法。沒有這一欄、讀不懂、版本比自己新、整理完什麼都沒有的回 nil。
    static func sheet(in text: String) -> TribeSheet? {
        guard let found = TribeWire.backup(parsed(text)?[key]), !found.isEmpty else { return nil }
        return found
    }

    /// 匯入檔裡的地塊。沒有這一欄、讀不懂、版本比自己新、清理完是空的都回 nil。
    static func plots(in text: String) -> [Int: TribePlot]? {
        guard let found = TribeWire.plots(parsed(text)?[key]), !found.isEmpty else { return nil }
        return found
    }

    static func parsed(_ text: String) -> JSONObject? {
        (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? JSONObject
    }
}
