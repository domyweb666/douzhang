import Foundation

/// 設定頁換成像素介面之後新加的字（介面改版 DD6，詞彙表 2026-12-24 那一節）。
/// 只有標籤那幾列多一小段「換穀子」；其他列名、說明都是原本的字（Words、WordsFull、VeggieText）。
enum WordsPixelSettings {
    /// 標籤那一列名字後面：「換穀子」（這個標籤專注完換哪一種物資；部落關掉不寫）
    static func tagGoods(_ goods: TribeGoods) -> String {
        "換\(WordsTribe.goodsName(goods))"
    }

    /// 標籤那一列讀屏念的：「專注，25 分」，部落開著再多念「，換穀子」
    static func tagSpoken(_ type: TagType, goods: String?) -> String {
        let base = "\(type.name)，\(Words.typeLen(type.len))"
        guard let goods else { return base }
        return "\(base)，\(goods)"
    }
}
