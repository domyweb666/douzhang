import Foundation

/// 鈴響頁換成像素介面之後新加的字（介面改版 DD4，詞彙表 2026-12-24 那一節）。
/// 份數從部落的規則算出來帶進來；算出來是 0（今天的物資領完了）那一塊整個不顯示，不寫在字裡。
/// 標題、按鈕、收據裡的字照舊在 Words、WordsInsight、WordsFeel。
enum WordsPixelBell {
    /// 半頁左上那一行：「專注・25 分」；延長過是「專注・25 分＋15」
    static func tripLabel(tag: String, len: Double, flow: Double) -> String {
        "\(tag)・\(Words.lenWithFlow(len, flow: flow))"
    }

    /// 點陣數字畫的那一截：「+25」
    static func plus(_ amount: Int) -> String {
        "+\(amount)"
    }

    /// 換到什麼那一行，讀屏念成一句：「換穀子 25 份」
    static func yieldSpoken(goods: TribeGoods, amount: Int) -> String {
        "換\(WordsTribe.goodsName(goods)) \(amount) 份"
    }

    /// 下面那一句說明：「收下之後倉庫有 150 份。」
    static func stockAfter(_ count: Int) -> String {
        "收下之後倉庫有 \(count) 份。"
    }
}
