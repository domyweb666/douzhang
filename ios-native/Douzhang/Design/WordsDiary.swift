import Foundation

/// 地窖「日記」那一頁的字（GG4，詞彙表 2026-12-25 那一節）。
/// 蓋好、到了新時代、作廢、一共專注多久用原本的字（WordsTribe、WordsTribeUI、Words），這裡只放新的。
/// 沒有的不寫 0：沒有份數就只寫幾趟，一趟都沒有又有作廢就寫「沒有收下的」。
enum WordsDiary {
    /// 只有作廢的那天，標頭右邊
    static let noneKept = "沒有收下的"
    static let today = "今天"
    static let stickers = "貼紙"
    /// 每天的標頭點了開那天的時間格
    static let hoursHint = "看這天的時間"
    /// 點一趟開那天的收據
    static let receiptHint = "看這天的收據"

    // MARK: 最上面那張

    /// 點陣的「8/17」
    static func stickerCount(_ got: Int, of total: Int) -> String {
        "\(got)/\(total)"
    }

    static func stickerSpoken(_ got: Int, of total: Int) -> String {
        "\(stickers)，\(total) 張拿到 \(got) 張"
    }

    // MARK: 這一週

    /// 「12 月，這一週」
    static func weekTitle(_ todayKey: String) -> String {
        guard let date = DayKeys.dateOf(todayKey) else { return "這一週" }
        return "\(Store.localCalendar().component(.month, from: date)) 月，這一週"
    }

    /// 一格疊不下的還有幾趟
    static func more(_ count: Int) -> String {
        "+\(count)"
    }

    /// 「星期五，12月25日，今天，2 趟」；沒有收下的就只念日子
    static func cellSpoken(_ cell: DiaryWeekCell) -> String {
        var parts = [Words.weekday(cell.key), Words.monthDay(cell.key)]
        if cell.isToday {
            parts.append(today)
        }
        if cell.trips > 0 {
            parts.append(trips(cell.trips))
        }
        return parts.joined(separator: "，")
    }

    // MARK: 一天的標頭

    /// 點陣的「12/25」
    static func dayDigits(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return "" }
        let parts = Store.localCalendar().dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 1)/\(parts.day ?? 1)"
    }

    /// 「星期五，今天」
    static func dayName(_ key: String, todayKey: String) -> String {
        key == todayKey ? "\(Words.weekday(key))，\(today)" : Words.weekday(key)
    }

    static func trips(_ count: Int) -> String {
        "\(count) 趟"
    }

    /// 標頭右邊：「2 趟，換到 90 份」。對不上帳（got 是 nil）或換到 0 份只寫幾趟；
    /// 只有作廢寫「沒有收下的」；只有部落的事那天不寫。
    static func daySum(trips count: Int, got: Int?, isVoidOnly: Bool) -> String? {
        if isVoidOnly {
            return noneKept
        }
        guard count > 0 else { return nil }
        guard let got, got > 0 else { return trips(count) }
        return "\(trips(count))，\(WordsPixelRack.got) \(got) 份"
    }

    static func daySpoken(_ key: String, todayKey: String, sum: String?) -> String {
        let parts = [Words.monthDay(key), dayName(key, todayKey: todayKey), sum]
        return parts.compactMap(\.self).joined(separator: "，")
    }

    // MARK: 繩上的一條

    /// 讀屏念一趟：「16:46，工作，看 yt，換到穀子 45 份」
    static func tripSpoken(time: String, tag: String, doing: String, got: String?) -> String {
        let parts = [time, tag, doing.isEmpty ? nil : doing, got]
        return parts.compactMap(\.self).joined(separator: "，")
    }

    /// 還在蓋的工地：「水井動工了」
    static func started(_ raise: TribeRaise) -> String {
        let name = raise.craft.map { WordsSpend.name($0) }
            ?? WordsTribe.thingName(raise.god, tier: raise.tier)
        return "\(name)動工了"
    }

    /// 「學會「揉土」」；學的是房子的蓋法就寫「學會「水井的蓋法」」
    static func learned(_ key: TreeKey) -> String {
        switch key {
        case let .node(node):
            let name = WordsTreeNodes.name(node)
            return learned(name: node.branch == .learn ? "\(name)的蓋法" : name)
        case let .join(kind):
            return learned(name: WordsTreeNodes.joinName(kind))
        }
    }

    static func learned(name: String) -> String {
        "學會「\(name)」"
    }

    /// 「拿到貼紙：營火點起來了」；連著拿到好幾張就一起列
    static func sticker(_ titles: [String]) -> String {
        "拿到貼紙：\(titles.joined(separator: "、"))"
    }

    /// 最新一趟下面那一行現況：「穀子 145 份，水井還差 155 份」。
    /// 已經夠了換「蓋得起水井了」；物資用完了（0 份）前半不寫。
    static func status(goods: TribeGoods, balance: Int, name: String, lack: Int) -> String {
        let ahead = lack > 0
            ? WordsPixelHome.bellGoalLack(name: name, lack: lack)
            : WordsPixelHome.bellGoalReady(name: name)
        guard balance > 0 else { return ahead }
        return "\(WordsTribe.goodsName(goods)) \(balance) 份，\(ahead)"
    }
}
