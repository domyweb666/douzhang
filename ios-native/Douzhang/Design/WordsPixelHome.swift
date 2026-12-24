import Foundation

/// 首頁三態換成像素介面之後新加的字（介面改版 DD2，詞彙表 2026-12-24 那一節）。
/// 一樣只講看得到的事：份數從規則算出來帶進來，算出來是 0（今天的物資領完了）就整行不顯示，不寫在字裡。
/// 其他的字照舊在 Words、WordsTribeUI、WordsTree。
enum WordsPixelHome {
    /// 待機，大時間下面那一行：「專注 25 分，換穀子 25 份」
    static func idleYield(tag: String, len: Double, goods: TribeGoods, amount: Int) -> String {
        "\(tag) \(Words.typeLen(len))，換\(WordsTribe.goodsName(goods)) \(amount) 份"
    }

    /// 專注中，大時間下面那一行：「走完換穀子 25 份」
    static func focusYield(goods: TribeGoods, amount: Int) -> String {
        "走完換\(WordsTribe.goodsName(goods)) \(amount) 份"
    }
}
