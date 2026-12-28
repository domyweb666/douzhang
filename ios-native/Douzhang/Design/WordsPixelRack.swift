import Foundation

/// 紀錄頁換成像素介面之後新加的字（介面改版 DD7，詞彙表 2026-12-24 那一節）。
/// 「換到」只講倉庫真的算進去的份數：部落關掉、對不上帳、算出來是 0 都整格不顯示，不寫在字裡。
/// 其他的字照舊在 Words、WordsRackCalendar、WordsStats。
enum WordsPixelRack {
    /// 分析最上面那張第三格的小字
    static let got = "換到"
    /// 天檢視最上面日期下面那一列的開頭
    static let dayGot = "這天換到"

    /// 第三格的數字：「145 份」
    static func gotCount(_ amount: Int) -> String {
        "\(amount) 份"
    }

    /// 每個標籤那一列右邊：「換到 65 份」。一個標籤可以帶回好幾種，所以只寫一共幾份
    static func tagGot(_ amount: Int) -> String {
        "\(got) \(gotCount(amount))"
    }

    /// 帶回哪幾種、各幾份：「木頭 15 份、石頭 10 份」
    static func goods(_ shares: [GroveShare]) -> String {
        shares.map { "\(WordsTribe.goodsName($0.goods)) \(gotCount($0.amount))" }
            .joined(separator: "、")
    }

    /// 一趟旁邊的點陣數字：「+65」
    static func plus(_ amount: Int) -> String {
        "+\(amount)"
    }

    /// 讀屏念一趟換到什麼：「換到石頭 65 份」「換到木頭 15 份、石頭 10 份」。
    /// 有包的一趟給 sack，後面多念等級：「換到石頭 68 份，A 級，多帶 23 份」
    static func gotSpoken(_ shares: [GroveShare], sack: SackOpen? = nil) -> String {
        got + goods(shares) + (sack.map(WordsSack.tail) ?? "")
    }

    /// 接在一趟原本那一句讀屏的字後面：「，換到石頭 65 份」
    static func gotTail(_ shares: [GroveShare]) -> String {
        "，" + gotSpoken(shares)
    }

    /// 讀屏念「這天換到」那一列：「這天換到石頭 65 份、顏料 30 份」
    static func dayGotSpoken(_ shares: [GroveShare]) -> String {
        dayGot + goods(shares)
    }
}
