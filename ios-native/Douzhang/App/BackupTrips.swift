import Foundation

/// 備份檔裡出門紀錄的那一欄：頂層多一個 "trips": { "v": 1, … }。純函式。
/// 做法跟 BackupTribe 一樣用插的，不重新編碼原文；兩欄可以同時在，誰先插都行。
enum BackupTrips {
    static let key = "trips"

    /// 在原文最後一個 } 前插入 ,"trips":{…}。沒有紀錄不插。
    /// 任何一步不對就回原文：原文不是物件、是空物件、已經有這一欄、插完解析出來跟原本的不一樣。
    static func spliced(_ text: String, sheet: TripSheet) -> String {
        guard !sheet.isEmpty, let before = BackupTribe.parsed(text), !before.isEmpty,
              before[key] == nil, let end = text.lastIndex(of: "}"),
              let piece = TripWire.json(TripWire.object(sheet)) else { return text }
        var next = text
        next.insert(contentsOf: ",\"\(key)\":\(piece)", at: end)
        // 插壞了的備份等於沒有備份：再解析一次，其他欄要一模一樣、紀錄要讀得回同一份
        guard var after = BackupTribe.parsed(next) else { return text }
        let hasSheet = TripWire.sheet(after[key]) == TripJoin.settled(sheet)
        after[key] = nil
        return hasSheet && NSDictionary(dictionary: after).isEqual(to: before) ? next : text
    }

    /// 匯入檔裡的出門紀錄。沒有這一欄、讀不懂、版本比自己新、是空的都回 nil。
    static func sheet(in text: String) -> TripSheet? {
        guard let found = TripWire.sheet(BackupTribe.parsed(text)?[key]),
              !found.isEmpty else { return nil }
        return found
    }
}

extension BackupFiles {
    /// 匯入檔裡的出門紀錄。檔太大、讀不到、沒有那一欄、讀不懂都是 nil（現有的留著）。
    static func readTrips(_ url: URL) -> TripSheet? {
        importText(url).flatMap { BackupTrips.sheet(in: $0) }
    }
}
