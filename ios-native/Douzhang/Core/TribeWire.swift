import Foundation

/// 擺法寫成字、從字讀回來：雲端的 `<這台的編號>/tribe.json`，與備份檔裡的 tribe 那一欄。
/// 純函式。來源不可信（別台的檔、手改過的備份）：一塊地不對只跳過那一塊，不拖垮整份。
enum TribeWire {
    static let fileName = "tribe.json"
    /// 2 加了新建築與付的明細。3（2026-12-24）房子降價、加樹的狀態（nodes、swaps）與地塊的 cost。
    /// 1、2 讀得懂；舊版看到 3 整檔不讀，才不會把新價錢蓋好的房子當成沒蓋完再送物資進去。
    /// 4（2026-12-28）地塊多 item 與付的物資、多 carry 與 pin；舊的資料一個字都不換算。
    /// 舊版看到 4 一樣整檔不讀，才不會把新房子照舊價錢夾掉再傳回來
    static let formatVersion = 4

    /// 檔裡的一塊：地上的東西與最後一次動的時刻，可能只有其中一樣
    private struct Entry {
        var plot: TribePlot?
        var mark: Millis?
    }

    // MARK: 寫

    /// 雲端檔的字。鍵排序過，同樣的內容每次寫出來一樣，才比得出有沒有變。
    static func text(_ sheet: TribeSheet) -> String? {
        var content = object(sheet)
        var marks = JSONObject()
        for (index, mark) in sheet.marks {
            marks[String(index)] = mark.rounded(.down)
        }
        content["marks"] = marks
        return json(content)
    }

    /// 備份檔裡那一欄：版本、地塊、樹的狀態、每一趟先裝什麼、釘的下一樣，不帶地塊的時刻（匯入那一刻全部重新蓋）。
    static func object(_ sheet: TribeSheet) -> JSONObject {
        var content = object(plots: sheet.plots)
        TreeWire.write(sheet.tree, into: &content)
        GroveCarry.write(sheet, into: &content)
        return content
    }

    /// 只有版本與地塊。
    static func object(plots: [Int: TribePlot]) -> JSONObject {
        var list = JSONObject()
        for (index, plot) in plots {
            list[String(index)] = write(plot)
        }
        return ["v": formatVersion, "plots": list]
    }

    /// 寫不出去的（時刻是 NaN 這類）回 nil：JSONSerialization 碰到會直接當掉，先問過。
    static func json(_ object: JSONObject) -> String? {
        guard JSONSerialization.isValidJSONObject(object) else { return nil }
        let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        return data.flatMap { String(bytes: $0, encoding: .utf8) }
    }

    /// 時刻寫整毫秒，跟番茄的雲端檔一樣。
    private static func write(_ plot: TribePlot) -> JSONObject {
        var object: JSONObject = [
            "typeId": plot.typeId,
            "tier": plot.tier,
            "paid": plot.paid,
            "startedAt": plot.startedAt.rounded(.down),
        ]
        if let doneAt = plot.doneAt {
            object["doneAt"] = doneAt.rounded(.down)
        }
        if let parts = plot.parts {
            object["parts"] = parts
        }
        if let cost = plot.cost {
            object["cost"] = cost
        }
        if let item = plot.item {
            object["item"] = item
        }
        return object
    }

    // MARK: 讀

    /// 雲端檔。太大、不是物件、沒有版本、版本比自己新：整檔不讀（nil）。
    /// 讀到的每一塊都驗過範圍，再補時刻、清理一次。
    static func sheet(_ data: Data) -> TribeSheet? {
        guard data.count <= Params.cloudTribeBytes,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? JSONObject,
              isKnown(object["v"]) else { return nil }
        let plots = JSONRead.object(object["plots"]) ?? [:]
        let marks = JSONRead.object(object["marks"]) ?? [:]
        var sheet = TribeSheet(tree: TreeWire.read(object))
        GroveCarry.read(object, into: &sheet)
        for key in Set(plots.keys).union(marks.keys) {
            guard let index = slot(key), let found = entry(plots[key], marks[key]) else { continue }
            sheet.plots[index] = found.plot
            sheet.marks[index] = found.mark
        }
        return TribeJoin.settled(TribeJoin.filled(sheet))
    }

    /// 備份檔裡的那一欄：跟雲端檔一樣，只是沒有地塊的時刻。
    /// 不是物件、沒有版本、版本比自己新回 nil；讀得懂的回清理過的（可能是空的）。
    static func backup(_ value: Any?) -> TribeSheet? {
        guard let found = plots(value), let object = JSONRead.object(value) else { return nil }
        var sheet = TribeSheet(plots: found, tree: TreeWire.read(object))
        GroveCarry.read(object, into: &sheet)
        return sheet
    }

    /// 備份檔那一欄裡的地塊。不是物件、沒有版本、版本比自己新回 nil；讀得懂的回清理過的地塊（可能是空的）。
    static func plots(_ value: Any?) -> [Int: TribePlot]? {
        guard let object = JSONRead.object(value), isKnown(object["v"]) else { return nil }
        var found: [Int: TribePlot] = [:]
        for (key, raw) in JSONRead.object(object["plots"]) ?? [:] {
            guard let index = slot(key), let plot = readPlot(raw) else { continue }
            found[index] = plot
        }
        return GroveItem.clean(found)
    }

    private static func isKnown(_ version: Any?) -> Bool {
        JSONRead.int(version).map { $0 <= formatVersion } ?? false
    }

    /// 鍵要是 0...35 的整數，而且就是那個數字平常的寫法（"007"、"+5" 不收）。
    private static func slot(_ key: String) -> Int? {
        guard let index = Int(key), (0 ..< TribeRule.plotCount).contains(index),
              String(index) == key else { return nil }
        return index
    }

    /// 地塊與時刻有寫的都要對，哪一樣不對就整塊不收（nil）。
    /// 地圖的新建築（第 2 版的檔才有）不收地上的東西，只留時刻：等於那一刻拆掉了，別台會跟著拿掉。
    private static func entry(_ rawPlot: Any?, _ rawMark: Any?) -> Entry? {
        var found = Entry()
        if let rawMark {
            guard let mark = readTime(rawMark) else { return nil }
            found.mark = mark
        }
        if let craft = JSONRead.object(rawPlot), isCraft(craft) {
            found.mark = found.mark ?? readTime(craft["doneAt"]) ?? readTime(craft["startedAt"])
            return found
        }
        if let rawPlot {
            guard let plot = readPlot(rawPlot) else { return nil }
            found.plot = plot
        }
        return found
    }

    private static func isCraft(_ object: JSONObject) -> Bool {
        JSONRead.string(object["typeId"]).map { TribeLand.isCraft($0) } ?? false
    }

    /// 標籤編號非空、不會太長；第幾棟是認得的；時刻在收的範圍內。
    /// 記的價錢要是整數、落在原價打七折到原價之間，不對就當沒有這一欄（用原價）；
    /// 份數夾在 0 到那一樣的價錢。
    private static func readPlot(_ value: Any?) -> TribePlot? {
        if let object = JSONRead.object(value), object["item"] != nil {
            return readGrove(object)
        }
        guard let object = JSONRead.object(value),
              let typeId = JSONRead.string(object["typeId"]),
              !typeId.isEmpty, typeId.count <= Params.cloudTribeIdChars,
              let tier = JSONRead.int(object["tier"]),
              let base = TribeLand.cost(typeId, tier: tier),
              let paid = JSONRead.int(object["paid"]),
              let startedAt = readTime(object["startedAt"]) else { return nil }
        var plot = TribePlot(
            typeId: typeId,
            tier: tier,
            paid: paid,
            startedAt: startedAt,
            doneAt: nil,
            parts: TribePurse.read(object["parts"]),
            cost: JSONRead.int(object["cost"])
        )
        let cost = TribeLand.price(plot) ?? base
        plot.cost = cost == base ? nil : cost
        plot.paid = min(max(paid, 0), cost)
        if let rawDone = object["doneAt"] {
            guard let doneAt = readTime(rawDone) else { return nil }
            plot.doneAt = doneAt
        }
        return plot
    }

    /// 有 item 的一塊：item 不認得、標籤編號或時刻不對就不收。第幾棟照 item；
    /// 付的明細先照抄讀得懂的，夾多少、總和是多少由 GroveItem.clean 算。
    private static func readGrove(_ object: JSONObject) -> TribePlot? {
        guard let item = JSONRead.string(object["item"]).flatMap({ GroveItem($0) }),
              let typeId = JSONRead.string(object["typeId"]), TreeRule.isTypeId(typeId),
              let startedAt = readTime(object["startedAt"]) else { return nil }
        var doneAt: Millis?
        if let rawDone = object["doneAt"] {
            guard let time = readTime(rawDone) else { return nil }
            doneAt = time
        }
        return TribePlot(
            typeId: typeId,
            tier: item.tier,
            paid: 0,
            startedAt: startedAt,
            doneAt: doneAt,
            parts: (JSONRead.object(object["parts"]) ?? [:]).compactMapValues { JSONRead.int($0) },
            item: item.text
        )
    }

    private static func readTime(_ value: Any?) -> Millis? {
        guard let time = JSONRead.number(value),
              Params.cloudTimes.contains(time) else { return nil }
        return time.rounded(.down)
    }
}
