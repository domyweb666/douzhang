import Foundation

/// 科技樹入口的膠囊、標題與換物資的字。樹頁自己的字在 WordsGrove.swift。
enum WordsTree {
    static let title = "科技樹"
    static let backSpoken = "回部落"
    private static let comma = "，"

    // MARK: 入口

    /// 首頁右上的膠囊：有蓋得起的就帶幾樣。
    static func pill(ready: Int) -> String {
        ready >= 1 ? "\(title) \(ready)" : title
    }

    static func pillSpoken(ready: Int) -> String {
        ready >= 1 ? "\(title)，蓋得起 \(ready) 樣" : title
    }
}

/// 換物資的字。
extension WordsTree {
    // MARK: 換物資

    static let swapTitle = "換物資"
    static let swapAgain = "重選要給的"

    static func swapNote(rate: Int, lot: Int) -> String {
        "\(rate) 份換 1 份，最少換 \(lot) 份。先選要給的，再選要拿的。"
    }

    static func swapGive(_ goods: TribeGoods) -> String {
        "給\(WordsTribe.goodsName(goods))"
    }

    static func swapGiveNote(amount: Int) -> String {
        "滿 \(amount) 份可以換"
    }

    /// 選好要給的之後：手上有幾份
    static func swapHave(balance: Int) -> String {
        WordsTribeUI.have(balance)
    }

    /// 選份數那一排
    static func swapCount(gave: Int, got: Int) -> String {
        "給 \(gave) 份，拿到 \(got) 份"
    }

    static let swapMinus = "－"
    static let swapPlus = "＋"
    static let swapMost = "最多"
    static let swapLess = "少換一點"
    static let swapMore = "多換一點"
    static let swapMostSpoken = "換到最多"

    static func swapTake(_ goods: TribeGoods) -> String {
        "拿\(WordsTribe.goodsName(goods))"
    }

    static func swapTakeNote(gave: Int, from goods: TribeGoods, got: Int) -> String {
        "用 \(gave) 份\(WordsTribe.goodsName(goods))換 \(got) 份"
    }

    static func swapped(gave: Int, from: TribeGoods, got: Int, into: TribeGoods) -> String {
        "\(gave) 份\(WordsTribe.goodsName(from))換成 \(got) 份\(WordsTribe.goodsName(into))"
    }

    static func swapSpoken(_ title: String, note: String, balance: Int) -> String {
        [title, note, WordsTribeUI.have(balance)].joined(separator: comma)
    }

    /// 換的紀錄滿了：列都按不下去，寫這一句。
    static func swapFull(_ most: Int) -> String {
        "已經換了 \(most) 次，不能再換了。"
    }
}
