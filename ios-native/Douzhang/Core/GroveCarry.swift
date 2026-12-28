import Foundation

/// 一趟的包先裝哪一種、裝到幾份。存檔裡寫成兩格的陣列：["wood", 160]。
struct GroveLoad: Equatable, Codable, Sendable {
    var goods: TribeGoods
    var upto: Int
}

extension GroveLoad {
    init(from decoder: Decoder) throws {
        var box = try decoder.unkeyedContainer()
        goods = try box.decode(TribeGoods.self)
        upto = try box.decode(Int.self)
        guard box.isAtEnd else {
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "more than two")
        }
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.unkeyedContainer()
        try box.encode(goods)
        try box.encode(upto)
    }
}

/// 釘的下一樣。item 是空字串＝選了不釘，auto＝按了「讓村民挑」；整個沒有（nil）＝沒意見，也是村民挑。
/// 按了讓村民挑要帶時刻，不能清成 nil：清掉的話，別台舊的「不釘」同步時會蓋回來。
struct GrovePin: Equatable, Codable, Sendable {
    static let auto = "auto"

    var item: String
    var time: Millis
}

/// 存檔第 4 版（2026-12-28）多的兩欄：每一趟先裝什麼（carry，鍵是那一趟的編號）與釘的下一樣（pin）。
/// 純函式：擋壞值、讀寫、合併。份數每次從紀錄算，這裡只記種類，所以怎麼合都變不出份數。
enum GroveCarry {
    static let key = "carry"
    static let pinKey = "pin"
    /// 從第幾版的檔才有這兩欄；更早的檔裡有也不看
    static let sinceVersion = 4
    /// 最多記幾趟。蓋完三十樣約六百趟，之後不再記
    static let most = 5000
    /// 一趟最多幾段、一段最多到幾份
    static let loadsMost = 2
    static let upto = 1 ... 100_000
    /// 編號最多幾個位元組：平常是 "r" 加十三位數
    static let keyChars = 32

    // MARK: 整理

    /// 一筆不對只丟那一筆，那一趟就照標籤。超過上限丟編號最新的：以前分好的不會變。
    static func settled(_ carry: [String: [GroveLoad]]) -> [String: [GroveLoad]] {
        // 平常每一筆都是好的：先看一遍，不用整份重抄（讀一次、合一次會走到好幾遍）
        let isClean = carry.allSatisfy { isKey($0.key) && isSound($0.value) }
        return capped(isClean ? carry : carry.filter { isKey($0.key) && isSound($0.value) })
    }

    private static func capped(_ carry: [String: [GroveLoad]]) -> [String: [GroveLoad]] {
        guard carry.count > most else { return carry }
        var kept: [String: [GroveLoad]] = [:]
        for id in carry.keys.sorted(by: isOlder).prefix(most) {
            kept[id] = carry[id]
        }
        return kept
    }

    /// 時刻取整毫秒。不認得的東西、小東西、時刻不在範圍內：當沒有釘過。
    static func settled(_ pin: GrovePin?) -> GrovePin? {
        guard let pin, Params.cloudTimes.contains(pin.time), isPin(pin.item) else { return nil }
        return GrovePin(item: pin.item, time: pin.time.rounded(.down))
    }

    private static func isPin(_ item: String) -> Bool {
        item.isEmpty || item == GrovePin.auto || (GroveItem(item)?.tier ?? 0) > 0
    }

    /// 改釘的（釘一樣、不釘、讓村民挑）：時刻一定比上一次的大，手機時鐘往回調過也贏得過舊的。
    static func pinned(_ item: String, now: Millis, after old: GrovePin?) -> GrovePin {
        GrovePin(item: item, time: TribeJoin.stamp(now, after: old?.time))
    }

    private static func isKey(_ text: String) -> Bool {
        !text.isEmpty && text.utf8.count <= keyChars
    }

    private static func isSound(_ loads: [GroveLoad]) -> Bool {
        (1 ... loadsMost).contains(loads.count) && loads.allSatisfy { upto.contains($0.upto) }
    }

    /// 編號是開始那一刻的毫秒：位數少的早，一樣多照字比。
    private static func isOlder(_ one: String, _ two: String) -> Bool {
        let left = one.utf8.count
        let right = two.utf8.count
        return left == right ? SyncJoin.precedes(one, two) : left < right
    }

    // MARK: 合

    /// 取聯集；同一趟兩邊不同留字小的。兩邊各自整理過才比，怎麼排、怎麼括都一樣。
    static func joined(
        _ left: [String: [GroveLoad]],
        _ right: [String: [GroveLoad]]
    ) -> [String: [GroveLoad]] {
        let both = settled(left).merging(settled(right)) { mine, theirs in
            mine != theirs && isSmaller(theirs, mine) ? theirs : mine
        }
        return capped(both)
    }

    /// 後改的贏，同一刻留字大的。沒有釘過的那邊沒有意見。
    static func joined(_ left: GrovePin?, _ right: GrovePin?) -> GrovePin? {
        guard let mine = settled(left) else { return settled(right) }
        guard let theirs = settled(right) else { return mine }
        if mine.time != theirs.time {
            return mine.time < theirs.time ? theirs : mine
        }
        return SyncJoin.precedes(mine.item, theirs.item) ? theirs : mine
    }

    /// 照 words 的字比。第一段物資不同就已經分出先後（沒有哪個名字是另一個的開頭），
    /// 不用整筆組成字：兩台五千筆都不同時，時間幾乎都花在組字。
    private static func isSmaller(_ one: [GroveLoad], _ two: [GroveLoad]) -> Bool {
        if let first = one.first?.goods, let second = two.first?.goods, first != second {
            return SyncJoin.precedes(first.rawValue, second.rawValue)
        }
        return SyncJoin.precedes(words(one), words(two))
    }

    /// 跟參考答案（logic.js 的 deep）同一種寫法，兩邊挑到的才會是同一筆。
    private static func words(_ loads: [GroveLoad]) -> String {
        "[" + loads.map { "[\($0.goods.rawValue),\($0.upto)]" }.joined(separator: ",") + "]"
    }

    // MARK: 寫、讀（雲端檔與備份那一欄，由 TribeWire 叫）

    /// 有東西才加那一欄。
    static func write(_ sheet: TribeSheet, into object: inout JSONObject) {
        if !sheet.carry.isEmpty {
            object[key] = sheet.carry.mapValues { loads -> [[Any]] in
                loads.map { [$0.goods.rawValue, $0.upto] }
            }
        }
        if let pin = sheet.pin {
            let made: JSONObject = ["item": pin.item, "time": pin.time.rounded(.down)]
            object[pinKey] = made
        }
    }

    /// 來源不可信：一筆不對只跳過那一筆，整欄不對當沒有。
    static func read(_ object: JSONObject, into sheet: inout TribeSheet) {
        guard let version = JSONRead.int(object["v"]), version >= sinceVersion else { return }
        var carry: [String: [GroveLoad]] = [:]
        for (id, raw) in JSONRead.object(object[key]) ?? [:] {
            carry[id] = readLoads(raw)
        }
        sheet.carry = settled(carry)
        sheet.pin = settled(readPin(object[pinKey]))
    }

    /// 有一段讀不懂就整筆不收。
    private static func readLoads(_ value: Any?) -> [GroveLoad]? {
        guard let list = value as? [Any] else { return nil }
        let loads = list.compactMap { raw -> GroveLoad? in
            guard let pair = raw as? [Any], pair.count == 2,
                  let goods = JSONRead.string(pair[0]).flatMap({ TribeGoods(rawValue: $0) }),
                  let upto = JSONRead.int(pair[1]) else { return nil }
            return GroveLoad(goods: goods, upto: upto)
        }
        return loads.count == list.count ? loads : nil
    }

    private static func readPin(_ value: Any?) -> GrovePin? {
        guard let object = JSONRead.object(value),
              let item = JSONRead.string(object["item"]),
              let time = JSONRead.number(object["time"]) else { return nil }
        return GrovePin(item: item, time: time)
    }
}
