import Foundation

/// 出門紀錄存在手機上的那一份（trips.v1.json）：要帶出門的 TripSheet，加上只留在這支手機的幾樣。
/// 最外層 {"v":1,"sheet":{…},"draft":7,"target":"3,-1","tried":["…"],
/// "tries":{"key":"r1","left":2},"stayed":""}；sheet 的寫法與雲端檔同一套（TripWire）。
/// 少了哪一欄都讀得進來。鍵名截圖走查的 make_state.py 也在用，不能改。
struct TripSaved: Equatable {
    static let formatVersion = 1

    var sheet = TripSheet()
    /// 還沒出過門時先拿來畫的那張地圖的種子；檔裡沒有是 nil，由小本子抽
    var draft: UInt32?
    /// 使用者選的那一格；沒有就是讓村民自己挑
    var target: LandSpot?
    /// 湊過沒成的，鍵是 MixRule.pair
    var tried: Set<String> = []
    var tries = TripTries()
    /// 部落關著時開始的那一顆的編號：之後打開部落、重開 app 都不補記
    var stayed = ""
}

/// 還能湊幾次。只對 key 那一顆算數，換了一顆就從頭來。
struct TripTries: Equatable {
    var key = ""
    var left = 0
    /// 鼓樓多給的那兩次是不是已經給了
    var isExtra = false
}

extension TripTries {
    init?(_ value: Any?) {
        guard let object = JSONRead.object(value), let key = JSONRead.string(object["key"]),
              let left = JSONRead.int(object["left"]) else { return nil }
        let isExtra = JSONRead.bool(object["extra"], or: false)
        self.init(key: key, left: min(max(left, 0), MixRule.tries), isExtra: isExtra)
    }
}

extension TripSaved {
    /// 讀不懂回 nil：不是物件、沒有版本、版本比自己新、有 sheet 那一段卻讀不出來。
    /// 最後那種也算，不然會把整份紀錄當成空的寫回去。
    init?(_ data: Data) {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? JSONObject,
              let version = JSONRead.int(object["v"]),
              version <= TripSaved.formatVersion else { return nil }
        if let raw = object["sheet"] {
            guard let found = TripWire.sheet(raw) else { return nil }
            sheet = found
        }
        draft = JSONRead.int(object["draft"]).flatMap { UInt32(exactly: $0) }
        target = JSONRead.string(object["target"]).flatMap { LandSpot($0) }
        tried = Set(JSONRead.strings(object["tried"]))
        tries = TripTries(object["tries"]) ?? TripTries()
        stayed = JSONRead.string(object["stayed"]) ?? ""
    }

    /// 寫不出去的（時刻是 NaN 這類）回 nil。
    var text: String? {
        let left: JSONObject = [
            "key": tries.key,
            "left": tries.left,
            "extra": tries.isExtra,
        ]
        var object: JSONObject = [
            "v": TripSaved.formatVersion,
            "sheet": TripWire.object(sheet),
            "tried": tried.sorted(),
            "tries": left,
            "stayed": stayed,
        ]
        if let draft {
            object["draft"] = Int(draft)
        }
        if let target {
            object["target"] = target.text
        }
        return TripWire.json(object)
    }
}
