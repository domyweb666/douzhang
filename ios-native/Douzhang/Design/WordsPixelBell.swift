import Foundation

/// 鈴響時的字（介面改版 DD4；12-25 改成跟計時中同一個畫面，詞彙表 2026-12-25 那一節）。
/// 份數從部落的規則算出來帶進來；算出來是 0（今天的物資領完了）就不寫，不出現「+0」。
/// 標題、按鈕的字照舊在 Words、WordsFeel。
enum WordsPixelBell {
    /// 左上牌子：「專注・25 分」；延長過是「專注・25 分＋15」
    static func tripLabel(tag: String, len: Double, flow: Double) -> String {
        "\(tag)・\(Words.lenWithFlow(len, flow: flow))"
    }

    /// 有寫在做什麼時接在那句後面：「寫企劃書，走完了」
    static let doneTail = "，走完了"

    /// 點陣數字畫的那一截：「+25」
    static func plus(_ amount: Int) -> String {
        "+\(amount)"
    }

    /// 大數字讀屏念成一句：「換穀子 25 份」
    static func yieldSpoken(goods: TribeGoods, amount: Int) -> String {
        "換\(WordsTribe.goodsName(goods)) \(amount) 份"
    }

    /// 大數字下面那一行：「石頭。收下之後倉庫有 165 份」；那個標籤沒有倉庫就只有「石頭」
    static func gainLine(_ goods: TribeGoods, stock: Int?) -> String {
        let name = WordsTribe.goodsName(goods)
        return stock.map { "\(name)。\(stockAfter($0))" } ?? name
    }

    static func stockAfter(_ count: Int) -> String {
        "收下之後倉庫有 \(count) 份"
    }

    /// 土層左右兩顆小鈕的上面那行；下面那行是「15 分」
    static let again = "再做"
}
