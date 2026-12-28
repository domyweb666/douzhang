import Foundation

// 手機與錶互傳的東西（WatchConnectivity）。手機是唯一的帳本：錶只說「想做什麼」（WristWish），
// 手機照現有的動作做完，回一份很小的狀態（WristCard）。錶不存紀錄、不自己改狀態。
// 這個檔與 WristFace.swift 手機、錶都編，只准用 Foundation；時刻一律是毫秒，不准轉成 Int：
// 舊款錶的 Int 只有 32 位元，毫秒時刻一轉就當掉。

/// 錶上看得到的一個標籤。長度的字由手機寫好（「25 分」）。
struct WristTag: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var lenText: String
    var tint: UInt32
}

/// 從幾點到幾點。
struct WristSpan: Codable, Equatable {
    var startAt: Millis
    /// nil 是「我自己決定」的休息：不倒數
    var endAt: Millis?
}

/// 存著的是哪一種。到點了沒由錶照 endAt 自己算（WristFace），所以這裡沒有「響了」。
enum WristStage: String, Codable {
    case idle, focus, rest
}

/// 傳給錶的那一小份狀態。
struct WristCard: Codable, Equatable {
    /// 完整版買了沒。沒買的那份其他欄位都是空的
    var hasFull: Bool
    var stage = WristStage.idle
    /// 計時中、休息中是那一段的標籤；待機是主畫面選著的那個
    var tag: WristTag?
    var span: WristSpan?
    /// 開了「休息完自動開始」：下一趟從幾點到幾點。手機在背景時不會再傳，錶要自己接下去
    var next: WristSpan?
    var tags: [WristTag] = []

    /// 沒買完整版時傳的那一份
    static let locked = WristCard(hasFull: false)
}

/// 一份狀態與它是手機幾點算的。
struct WristNote: Codable, Equatable {
    var card: WristCard
    var madeAt: Millis
}

/// 錶想做的一件事。
struct WristWish: Codable, Equatable {
    enum Move: String, Codable {
        /// 什麼都不做，只要最新的那一份（錶的 app 一打開就問一次）
        case look
        case start, keep, back
    }

    /// 這一下的編號：重送的認得出來
    var id: String
    var move: Move
    /// 按下的時刻
    var pressedAt: Millis
    /// 按下時錶上看到的是哪一段（WristFace.mark）：手機那邊已經不是這一段就不做
    var seen: String
    /// 開始哪一個標籤，只有 start 有
    var tagId: String?
}

/// 手機沒做的原因。
enum WristNo: String, Codable {
    /// 到得太晚
    case late
    /// 手機上已經不是錶看到的那一段
    case changed
    /// 沒有完整版
    case noFull
    /// 還問不到買了沒
    case checking
    /// 手機的存檔讀不懂、或收到看不懂的東西，要人到手機上看
    case trouble
}

/// 手機的回答：做了沒，加上最新的那一份。
struct WristAnswer: Codable, Equatable {
    /// 沒做的原因；做了（或本來就做過了、只是來看）是 nil
    var refusal: WristNo?
    /// 還問不到買了沒的時候沒有
    var note: WristNote?
}

/// 裝進 WatchConnectivity 那包字典的寫法。
enum WristWire {
    static let wish = "wish"
    static let note = "note"
    static let answer = "answer"

    static func pack(_ value: some Encodable, as key: String) -> [String: Any] {
        guard let data = try? JSONEncoder().encode(value) else { return [:] }
        return [key: data]
    }

    /// 沒有這一欄、看不懂（兩邊版本不同）都是 nil。
    static func open<Value: Decodable>(
        _ type: Value.Type,
        from parcel: [String: Any],
        key: String
    ) -> Value? {
        guard let data = parcel[key] as? Data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// 兩邊都要照的數字。
enum WristLimit {
    /// 錶送出去等多久算沒回應；手機收到超過這麼久以前按的也不做。
    /// 兩邊同一個數：錶說了「沒有回應」之後，前一下就不會再生效，再按一次不會變兩趟
    static let waitMs = 10000.0
    /// 到點後多久內看到才震。放下手腕很久才抬起來看，不補震
    static let buzzMs = 3000.0
    /// 手機轉來的通知可能比錶的時鐘早一點點到
    static let earlyMs = 1500.0
    static let msPerSecond = 1000.0
    static let secondsPerMinute = 60
}
