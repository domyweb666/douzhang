import Foundation

/// 日記「整個月」的字（GG5，詞彙表 2026-12-26 那一節）。
/// 「這個月」那一段只寫事實，不跟上個月比；沒有的那半句不寫，不寫 0。
extension WordsDiary {
    static let wholeMonth = "整個月"
    static let backToWeek = "回這一週"
    static let monthUnit = "月"
    static let monthEmpty = "這個月還沒有紀錄。"
    /// 圖例：格子最下面那個小圖是什麼
    static let monthMark = "那天蓋好了東西"
    static let prevMonth = "上個月"
    static let nextMonth = "下個月"
    /// 點一天：回到日記的那一天
    static let monthDayHint = "看這一天"

    /// 蓋好的名字最多列幾個，再多寫「等 7 樣」
    private static let namesMost = 3

    /// 點陣的月份「12」
    static func monthDigits(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return "" }
        return String(Store.localCalendar().component(.month, from: date))
    }

    /// 那一段的標題：現在這個月寫「這個月」，翻到以前寫「11 月」
    static func monthSumTitle(_ key: String, isNow: Bool) -> String {
        isNow ? Words.thisMonth : "\(monthDigits(key)) \(monthUnit)"
    }

    /// 第一行：「專注 9 小時，收下 12 趟，換到 540 份。」。對不上帳、換到 0 份就少最後半句；
    /// 只有作廢寫「沒有收下的。」；整個月什麼都沒有寫「這個月還沒有紀錄。」；只有部落的事這行不出現。
    static func monthFocus(_ sum: DiaryMonthSum, got: Int?) -> String? {
        guard sum.hasKnots else { return monthEmpty }
        guard sum.trips > 0 else { return sum.voids > 0 ? "\(noneKept)。" : nil }
        var parts = ["收下 \(trips(sum.trips))"]
        if sum.minutes.rounded() > 0 {
            parts.insert("專注 \(Words.duration(sum.minutes))", at: 0)
        }
        if let got, got > 0 {
            parts.append("\(WordsPixelRack.got) \(got) 份")
        }
        return sentence(parts)
    }

    /// 第二行：「蓋好農田，學會 2 樣，拿到 2 張貼紙。」；都沒有就不出現
    static func monthTribe(_ sum: DiaryMonthSum) -> String? {
        var parts: [String] = []
        let names = sum.built.map(raiseName).reduce(into: [String]()) { row, name in
            if !row.contains(name) {
                row.append(name)
            }
        }
        if !names.isEmpty {
            let shown = names.prefix(namesMost).joined(separator: "、")
            let tail = names.count > namesMost ? "等 \(names.count) 樣" : ""
            parts.append("蓋好\(shown)\(tail)")
        }
        if sum.learned > 0 {
            parts.append("學會 \(sum.learned) 樣")
        }
        if sum.stickers > 0 {
            parts.append("拿到 \(sum.stickers) 張\(stickers)")
        }
        return parts.isEmpty ? nil : sentence(parts)
    }

    /// 圖例一個標籤：「工作換穀子」；部落關掉只寫標籤名
    static func legend(tag: String, goods: TribeGoods?) -> String {
        guard let goods else { return tag }
        return "\(tag)換\(WordsTribe.goodsName(goods))"
    }

    /// 蓋好的那一樣叫什麼：房子照神與第幾棟，物資做的東西有自己的名字
    static func raiseName(_ raise: TribeRaise) -> String {
        raise.craft.map { WordsSpend.name($0) }
            ?? WordsTribe.thingName(raise.god, tier: raise.tier)
    }

    /// 讀屏念一格：「星期五，12月25日，今天，2 趟，水井蓋好了」
    static func monthCellSpoken(_ cell: DiaryMonthCell) -> String {
        var parts = [Words.weekday(cell.key), Words.monthDay(cell.key)]
        if cell.isToday {
            parts.append(today)
        }
        if cell.trips > 0 {
            parts.append(trips(cell.trips))
        } else if cell.isHollow {
            parts.append(noneKept)
        }
        if let mark = cell.mark {
            parts.append(WordsTribe.history(.built(mark)))
        }
        return parts.joined(separator: "，")
    }

    private static func sentence(_ parts: [String]) -> String {
        parts.joined(separator: "，") + "。"
    }
}
