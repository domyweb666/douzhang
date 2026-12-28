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

    /// 每個標籤那一列右邊、「這天換到」後面的每一樣：「石頭 65 份」
    static func tagGot(goods: TribeGoods, amount: Int) -> String {
        "\(WordsTribe.goodsName(goods)) \(amount) 份"
    }

    /// 一趟旁邊的點陣數字：「+65」
    static func plus(_ amount: Int) -> String {
        "+\(amount)"
    }

    /// 讀屏念一趟、一個標籤換到什麼：「換到石頭 65 份」。
    /// 有包的一趟給 sack，後面多念等級：「換到石頭 68 份，A 級，多帶 23 份」
    static func gotSpoken(goods: TribeGoods, amount: Int, sack: SackOpen? = nil) -> String {
        got + tagGot(goods: goods, amount: amount) + (sack.map(WordsSack.tail) ?? "")
    }

    /// 接在一趟、一個標籤原本那一句讀屏的字後面：「，換到石頭 65 份」
    static func gotTail(goods: TribeGoods, amount: Int, sack: SackOpen? = nil) -> String {
        "，" + gotSpoken(goods: goods, amount: amount, sack: sack)
    }

    /// 讀屏念「這天換到」那一列：「這天換到石頭 65 份、顏料 30 份」
    static func dayGotSpoken(_ parts: [String]) -> String {
        dayGot + parts.joined(separator: "、")
    }
}
