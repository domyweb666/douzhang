import Foundation

/// 擺法寫成字、從字讀回來：雲端的 `<這台的編號>/tribe.json`，與備份檔裡的 tribe 那一欄。
/// 純函式。來源不可信（別台的檔、手改過的備份）：一塊地不對只跳過那一塊，不拖垮整份。
enum TribeWire {
    static let fileName = "tribe.json"
    /// 2 加了新建築與付的明細。1 讀得懂；舊版看到 2 整檔不讀，才不會把建築當成房子改壞
    static let formatVersion = 2

    /// 檔裡的一塊：地上的東西與最後一次動的時刻，可能只有其中一樣
    private struct Entry {
        var plot: TribePlot?
        var mark: Millis?
    }

    // MARK: 寫

    /// 雲端檔的字。鍵排序過，同樣的內容每次寫出來一樣，才比得出有沒有變。
    static func text(_ sheet: TribeSheet) -> String? {
        var content = object(plots: sheet.plots)
        var marks = JSONObject()
        for (index, mark) in sheet.marks {
            marks[String(index)] = mark.rounded(.down)
        }
        content["marks"] = marks
        return json(content)
    }

    /// 備份檔裡那一欄：只有版本與地塊，不帶時刻（匯入那一刻全部重新蓋）。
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
        var sheet = TribeSheet()
        for key in Set(plots.keys).union(marks.keys) {
            guard let index = slot(key), let found = entry(plots[key], marks[key]) else { continue }
            sheet.plots[index] = found.plot
            sheet.marks[index] = found.mark
        }
        return TribeJoin.settled(TribeJoin.filled(sheet))
    }

    /// 備份檔裡的那一欄。不是物件、沒有版本、版本比自己新回 nil；讀得懂的回清理過的地塊（可能是空的）。
    static func plots(_ value: Any?) -> [Int: TribePlot]? {
        guard let object = JSONRead.object(value), isKnown(object["v"]) else { return nil }
        var found: [Int: TribePlot] = [:]
        for (key, raw) in JSONRead.object(object["plots"]) ?? [:] {
            guard let index = slot(key), let plot = readPlot(raw) else { continue }
            found[index] = plot
        }
        return TribeLand.clean(found)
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
    private static func entry(_ rawPlot: Any?, _ rawMark: Any?) -> Entry? {
        var found = Entry()
        if let rawPlot {
            guard let plot = readPlot(rawPlot) else { return nil }
            found.plot = plot
        }
        if let rawMark {
            guard let mark = readTime(rawMark) else { return nil }
            found.mark = mark
        }
        return found
    }

    /// 標籤編號非空、不會太長；第幾棟是認得的；份數夾在 0 到那一樣的價錢；時刻在收的範圍內。
    private static func readPlot(_ value: Any?) -> TribePlot? {
        guard let object = JSONRead.object(value),
              let typeId = JSONRead.string(object["typeId"]),
              !typeId.isEmpty, typeId.count <= Params.cloudTribeIdChars,
              let tier = JSONRead.int(object["tier"]),
              let cost = TribeLand.cost(typeId, tier: tier),
              let paid = JSONRead.int(object["paid"]),
              let startedAt = readTime(object["startedAt"]) else { return nil }
        var plot = TribePlot(
            typeId: typeId,
            tier: tier,
            paid: min(max(paid, 0), cost),
            startedAt: startedAt,
            doneAt: nil,
            parts: TribePurse.read(object["parts"])
        )
        if let rawDone = object["doneAt"] {
            guard let doneAt = readTime(rawDone) else { return nil }
            plot.doneAt = doneAt
        }
        return plot
    }

    private static func readTime(_ value: Any?) -> Millis? {
        guard let time = JSONRead.number(value),
              Params.cloudTimes.contains(time) else { return nil }
        return time.rounded(.down)
    }
}
