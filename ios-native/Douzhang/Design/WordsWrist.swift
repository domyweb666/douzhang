/// 錶上的字。手機與錶都編這個檔（錶編不進 Words）；跟手機同一個詞的，WristWordsTests 會查有沒有一樣。
enum WristWords {
    static let start = "開始"
    static let keep = "收下"
    static let back = "回來了"
    static let focusing = "專注中"
    static let ripe = "到了"
    static let resting = "休息中"
    static let pickTag = "選標籤"
    static let minuteUnit = "分"

    /// 沒有完整版
    static let fullName = "Apple Watch 計時"
    static let fullWhere = "在 iPhone 上打開完整版"
    /// 裝好後還沒跟手機說過話
    static let firstOpen = "先打開 iPhone 上的專注部落"

    // MARK: 按不下去、沒做成。每句說現在怎樣或接下來做什麼

    static let far = "iPhone 不在旁邊"
    static let silent = "iPhone 沒有回應，再按一次"
    static let sending = "等一下"

    static func refused(_ reason: WristNo) -> String {
        switch reason {
        case .late: silent
        case .changed: "iPhone 上已經換了"
        case .noFull: fullWhere
        case .checking: "iPhone 還在看有沒有買完整版"
        case .trouble: "先打開 iPhone 看一下"
        }
    }

    /// 讀屏：「寫作，還剩 12 分」
    static func leftA11y(_ tag: String, minutes: Int) -> String {
        "\(tag)，還剩 \(minutes) 分"
    }

    static func tagA11y(_ tag: String, len: String) -> String {
        "\(tag)，\(len)"
    }
}
