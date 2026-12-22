import Foundation

/// 出門紀錄存在手機上的那一份（trips.v1.json）：要帶出門的 TripSheet，加上只留在這支手機的幾樣。
/// 最外層 {"v":1,"sheet":{…},"chosen":"…","seen":[…],"stayed":"…"}；sheet 的寫法與雲端檔同一套（TripWire）。
/// 少了哪一欄都讀得進來，不認得的編號只丟那一個。
struct TripSaved: Equatable {
    static let formatVersion = 1

    var sheet = TripSheet()
    /// 上次選的地點；沒有就是讓村民自己挑
    var chosen: TripPlace?
    /// 看過的發現
    var seen: Set<TripFind> = []
    /// 部落關著時開始的那一顆的編號：之後打開部落、重開 app 都不補記
    var stayed = ""
}

extension TripSaved {
    /// 不是物件、沒有版本、版本比自己新都回 nil。
    init?(_ data: Data) {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? JSONObject,
              let version = JSONRead.int(object["v"]),
              version <= TripSaved.formatVersion else { return nil }
        sheet = TripWire.sheet(object["sheet"]) ?? TripSheet()
        chosen = JSONRead.string(object["chosen"]).flatMap { TripPlace(rawValue: $0) }
        seen = Set(JSONRead.strings(object["seen"]).compactMap { TripFind(id: $0) })
        stayed = JSONRead.string(object["stayed"]) ?? ""
    }

    /// 寫不出去的（時刻是 NaN 這類）回 nil。
    var text: String? {
        var object: JSONObject = [
            "v": TripSaved.formatVersion,
            "sheet": TripWire.object(sheet),
            "seen": seen.map(\.id).sorted(),
        ]
        if let chosen {
            object["chosen"] = chosen.rawValue
        }
        if !stayed.isEmpty {
            object["stayed"] = stayed
        }
        return TripWire.json(object)
    }
}
