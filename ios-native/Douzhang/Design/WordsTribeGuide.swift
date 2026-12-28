import Foundation

/// 新手的前兩趟：村民頭上泡泡的三句話、第一次的選單那一行，與物資花光的說法（詞彙表 2026-12-25）。
enum WordsTribeGuide {
    /// 收下第一趟之後
    static let plant = "搬回來了！這些夠蓋第一樣，\n點一塊地。"
    /// 第一樣蓋好之後。名字是下一樣的：「下一趟先搬農田缺的，想換就去科技樹釘別的。」
    static func next(_ item: GroveItem?) -> String {
        guard let item else { return "下一趟搬回來的，\n再挑一樣蓋。" }
        let name = WordsTribe.thingName(item.god, tier: item.tier)
        return "下一趟先搬\(name)缺的，\n想換就去科技樹釘別的。"
    }

    /// 物資條那一格花光時代替數字
    static let usedUp = "用完了"

    /// 第一次打開。物資跟著現在選的標籤換。
    static func focus(_ goods: TribeGoods) -> String {
        "按「\(Words.start)」去專注，\n我去幫你搬\(WordsTribe.goodsName(goods))。"
    }

    /// 泡泡讀屏念什麼：換行只是排版，念的時候接起來。
    static func spoken(_ line: String) -> String {
        "村民說：" + line.replacingOccurrences(of: "\n", with: "")
    }

    /// 第一次的選單下面那一行：這次為什麼是這個數字、之後要幾份。
    static func firstNote(_ offer: TribeOffer, gain: TribeGain?) -> String {
        let name = WordsTribe.thingName(offer.god, tier: offer.tier)
        let later = "一個 \(TribeRule.smallCost) 份。"
        guard offer.cost < TribeRule.smallCost else {
            return "第一樣東西收 \(offer.cost) 份，之後的\(name)也是\(later)"
        }
        // 收過不只一趟才蓋的，倉庫裡的就不只這一趟換到的
        let isTrip = gain?.goods == offer.goods && gain?.amount == offer.cost
        let from = isTrip ? "這一趟換到" : "倉庫有"
        return "第一樣東西，\(from)幾份就收幾份。之後的\(name)\(later)"
    }

    /// 休息那頁大時間下面那一行：「麥田蓋好了」。
    static func built(_ thing: TribeBuilt) -> String {
        "\(WordsTribe.thingName(thing.god, tier: thing.tier))蓋好了"
    }
}
