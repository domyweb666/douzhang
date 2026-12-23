import Foundation

/// 出門紀錄寫成字、從字讀回來：雲端的 `<這台的編號>/trips.json`、備份檔的 trips 那一欄、
/// 手機上的檔裡 sheet 那一段都是同一種。純函式。
/// 來源不可信（別台的檔、手改過的備份）：一筆不對只跳過那一筆，不拖垮整份。
enum TripWire {
    static let fileName = "trips.json"
    static let formatVersion = 1
    /// 石輪、乾糧、石頭屋旁邊，照這個順序寫
    private static let marks = (wheel: "w", food: "f", near: "s")

    // MARK: 寫

    /// 時刻寫整毫秒，跟番茄的雲端檔一樣。
    static func object(_ sheet: TripSheet) -> JSONObject {
        var answers = JSONObject()
        for (id, answer) in sheet.answers {
            let made: JSONObject = ["pick": answer.pick, "at": answer.time.rounded(.down)]
            answers[String(id)] = made
        }
        var content: JSONObject = [
            "v": formatVersion,
            "orders": sheet.orders.mapValues { text($0) },
            "answers": answers,
            "mixes": sheet.mixes.mapValues { $0.rounded(.down) },
            "buys": sheet.buys.mapValues { write($0) },
        ]
        if let land = sheet.land {
            let made: JSONObject = ["seed": Int(land.seed), "at": land.time.rounded(.down)]
            content["land"] = made
        }
        return content
    }

    /// 一趟寫成一個字串："0,-1;0,-2;1,-2+2,-2|forest-1|wf|5|3,4"，
    /// 依序是走哪幾格、抽到的、記號、搬得動幾份、隊伍那格。省空間，合併也能直接比大小。
    static func text(_ order: TripOrder) -> String {
        let legs = order.legs
            .map { leg in leg.map(\.text).joined(separator: "+") }
            .joined(separator: ";")
        let parts = [
            legs,
            order.gift?.id ?? "",
            markText(order),
            order.haul == 0 ? "" : String(order.haul),
            order.team?.text ?? "",
        ]
        return parts.joined(separator: "|")
    }

    private static func markText(_ order: TripOrder) -> String {
        (order.wheel ? marks.wheel : "") + (order.hasFood ? marks.food : "")
            + (order.isNear ? marks.near : "")
    }

    private static func write(_ buy: TripBuy) -> JSONObject {
        var object: JSONObject = ["parts": buy.parts, "at": buy.time.rounded(.down)]
        if let spot = buy.spot {
            object["spot"] = spot.text
        }
        return object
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
            sheet.orders[id] = JSONRead.string(raw).flatMap { order($0) }
        }
        for (key, raw) in JSONRead.object(object["answers"]) ?? [:] {
            // 題號要是平常的寫法（"01"、"+1" 不收），不然兩個鍵會搶同一題
            guard let id = Int(key), String(id) == key else { continue }
            sheet.answers[id] = readAnswer(raw)
        }
        for (id, raw) in JSONRead.object(object["mixes"]) ?? [:] {
            sheet.mixes[id] = JSONRead.number(raw)
        }
        for (key, raw) in JSONRead.object(object["buys"]) ?? [:] {
            sheet.buys[key] = readBuy(raw)
        }
        sheet.land = readLand(object["land"])
        // 編號、步數、座標、題號、選項、份數、時刻的範圍都在這裡驗
        return TripJoin.settled(sheet)
    }

    /// 只收自己會寫出來的那一種寫法，不然兩台比大小會比出不一樣的結果。
    static func order(_ text: String) -> TripOrder? {
        let parts = text.split(separator: "|", omittingEmptySubsequences: false).map { String($0) }
        guard parts.count == 5, let legs = readLegs(parts[0]) else { return nil }
        var made = TripOrder(legs: legs)
        made.gift = TripRule.finds[parts[1]]
        made.wheel = parts[2].contains(marks.wheel)
        made.hasFood = parts[2].contains(marks.food)
        made.isNear = parts[2].contains(marks.near)
        made.haul = Int(parts[3]) ?? 0
        made.team = LandSpot(parts[4])
        // 讀不懂的欄位上面都當成沒有，寫回去就跟原文不一樣
        return self.text(made) == text ? made : nil
    }

    /// 空字串是沒有要走的；哪一格寫法不對回 nil。
    private static func readLegs(_ text: String) -> [[LandSpot]]? {
        guard !text.isEmpty else { return [] }
        var legs: [[LandSpot]] = []
        for part in text.split(separator: ";", omittingEmptySubsequences: false) {
            let words = part.split(separator: "+", omittingEmptySubsequences: false)
            let leg = words.compactMap { LandSpot(String($0)) }
            guard leg.count == words.count else { return nil }
            legs.append(leg)
        }
        return legs
    }

    /// 份數有一項不對、時刻不對、有寫哪一格卻讀不懂，都整筆不收。
    private static func readBuy(_ value: Any?) -> TripBuy? {
        guard let object = JSONRead.object(value), let parts = TribePurse.read(object["parts"]),
              let time = JSONRead.number(object["at"]) else { return nil }
        guard let raw = object["spot"] else { return TripBuy(parts: parts, time: time) }
        guard let spot = JSONRead.string(raw).flatMap({ LandSpot($0) }) else { return nil }
        return TripBuy(parts: parts, time: time, spot: spot)
    }

    /// 種子不是 32 位元的整數就當沒有。
    private static func readLand(_ value: Any?) -> LandSeed? {
        guard let object = JSONRead.object(value), let raw = JSONRead.int(object["seed"]),
              let seed = UInt32(exactly: raw), let time = JSONRead.number(object["at"])
        else {
            return nil
        }
        return LandSeed(seed: seed, time: time)
    }

    private static func readAnswer(_ value: Any?) -> TripAnswer? {
        guard let object = JSONRead.object(value), let pick = JSONRead.int(object["pick"]),
              let time = JSONRead.number(object["at"]) else { return nil }
        return TripAnswer(pick: pick, time: time)
    }
}
