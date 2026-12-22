import Foundation

/// 出門紀錄寫成字、從字讀回來：雲端的 `<這台的編號>/trips.json`、備份檔的 trips 那一欄、
/// 手機上的檔裡 sheet 那一段都是同一種。純函式。
/// 來源不可信（別台的檔、手改過的備份）：一筆不對只跳過那一筆，不拖垮整份。
enum TripWire {
    static let fileName = "trips.json"
    static let formatVersion = 1

    // MARK: 寫

    /// 時刻寫整毫秒，跟番茄的雲端檔一樣。
    static func object(_ sheet: TripSheet) -> JSONObject {
        var answers = JSONObject()
        for (id, answer) in sheet.answers {
            let made: JSONObject = ["pick": answer.pick, "at": answer.at.rounded(.down)]
            answers[String(id)] = made
        }
        return [
            "v": formatVersion,
            "orders": sheet.orders,
            "answers": answers,
            "shelf": sheet.shelf,
            "shelfAt": sheet.shelfAt.rounded(.down),
        ]
    }

    /// 寫不出去的（時刻是 NaN 這類）回 nil。鍵排序過，同樣的內容每次寫出來一樣。
    static func json(_ object: JSONObject) -> String? {
        TribeWire.json(object)
    }

    /// 雲端檔的字。
    static func text(_ sheet: TripSheet) -> String? {
        json(object(sheet))
    }

    // MARK: 讀

    /// 雲端檔。太大、不是物件、沒有版本、版本比自己新：整檔不讀（nil）。
    static func sheet(_ data: Data) -> TripSheet? {
        guard data.count <= Params.cloudTripBytes else { return nil }
        let value: Any? = try? JSONSerialization.jsonObject(with: data)
        return sheet(value)
    }

    /// 備份檔裡的那一欄。不是物件、沒有版本、版本比自己新回 nil；讀得懂的回整理過的（可能是空的）。
    static func sheet(_ value: Any?) -> TripSheet? {
        guard let object = JSONRead.object(value), let version = JSONRead.int(object["v"]),
              version <= formatVersion else { return nil }
        var sheet = TripSheet()
        for (id, raw) in JSONRead.object(object["orders"]) ?? [:] {
            sheet.orders[id] = JSONRead.string(raw)
        }
        for (key, raw) in JSONRead.object(object["answers"]) ?? [:] {
            // 題號要是平常的寫法（"01"、"+1" 不收），不然兩個鍵會搶同一題
            guard let id = Int(key), String(id) == key else { continue }
            sheet.answers[id] = readAnswer(raw)
        }
        if let shelfAt = JSONRead.number(object["shelfAt"]) {
            sheet.shelfAt = shelfAt
            sheet.shelf = JSONRead.strings(object["shelf"])
        }
        // 編號、題號、選項、時刻的範圍都在這裡驗
        return TripJoin.settled(sheet)
    }

    private static func readAnswer(_ value: Any?) -> TripAnswer? {
        guard let object = JSONRead.object(value), let pick = JSONRead.int(object["pick"]),
              let time = JSONRead.number(object["at"]) else { return nil }
        return TripAnswer(pick: pick, at: time)
    }
}
