import Foundation

/// 番茄架行事曆的字（12-13 照抄蒜日子的版面）：標題列、左上選單、月檢視、當天面板、時間軸。
/// 「今天」鈕的箭頭與讀屏句照蒜日子 TodayOnScreen。
extension Words {
    static let rackMenuA11y = "選單：切換檢視、分析"
    static let rackMenuClose = "關閉選單"
    static let rackToday = "今天"
    static let rackPanelClose = "收合"
    static let rackVoid = "作廢"

    /// 「今天」鈕上的字：箭頭指向今天在哪，月曆上下、時間軸左右。今天在畫面上時鈕藏起來，字照舊佔位置。
    static func rackTodayLabel(_ place: TodayPlace, vertical: Bool) -> String {
        switch (place, vertical) {
        case (.earlier, true): "今天 ↑"
        case (.later, true): "今天 ↓"
        case (.earlier, false): "← 今天"
        case (.later, false): "今天 →"
        case (.shown, _): rackToday
        }
    }

    /// 讀屏念的：箭頭念出來聽不懂，改講今天在哪。
    static func rackTodayA11y(_ place: TodayPlace, vertical: Bool) -> String {
        switch (place, vertical) {
        case (.earlier, true): "回到今天，今天在上面"
        case (.later, true): "回到今天，今天在下面"
        case (.earlier, false): "回到今天，今天在前面"
        case (.later, false): "回到今天，今天在後面"
        case (.shown, _): "回到今天"
        }
    }

    /// 標題的大字「12月」與旁邊的小字「2026」。讀不懂的鍵原樣寫。
    static func rackMonth(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return key }
        return "\(Store.localCalendar().component(.month, from: date))月"
    }

    static func rackYear(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return "" }
        return String(Store.localCalendar().component(.year, from: date))
    }

    static func rackTitleA11y(_ key: String) -> String {
        "\(rackYear(key)) 年 \(rackMonth(key))"
    }

    /// 格子上的日期：每月 1 號寫「12/1」，其餘只寫日。
    static func rackCell(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return key }
        let parts = Store.localCalendar().dateComponents([.month, .day], from: date)
        let day = parts.day ?? 0
        return day == 1 ? "\(parts.month ?? 0)/1" : String(day)
    }

    /// 當天面板的標題「12/11 週五」。
    static func rackPanelDay(_ key: String) -> String {
        guard let date = DayKeys.dateOf(key) else { return key }
        let parts = Store.localCalendar().dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 0)/\(parts.day ?? 0) " + rackWeekday(key)
    }

    /// 「週五」：3 天、天的日期上面與天檢視那一列。週檢視一欄太窄，只寫「五」（weekdayShort）。
    static func rackWeekday(_ key: String) -> String {
        "週" + weekdayShort[DayKeys.weekdayIndex(key)]
    }

    /// 攤開的週一格放不下的：「還有 2 顆」。
    static func rackMore(_ count: Int) -> String {
        "還有 \(count) 顆"
    }

    /// 時間軸左邊的整點「08:00」。
    static func rackHour(_ hour: Int) -> String {
        hour < 10 ? "0\(hour):00" : "\(hour):00"
    }

    /// 天檢視方塊的第一行：「09:15　寫稿」，只放得下一行時接在做什麼「09:15　寫稿・年終回顧收尾」。
    static func rackBlockHead(_ start: Millis, name: String, doing: String = "") -> String {
        TimeText.hhmm(start) + "　" + name + (doing.isEmpty ? "" : "・\(doing)")
    }

    /// 當天面板一列標籤名後面接的在做什麼：「寫稿　年終回顧第二段」。
    static func rackDoingTail(_ doing: String) -> String {
        "　" + doing
    }

    /// 當天面板作廢那列的第二行：「第 7 分鐘・有人找：接電話」。
    static func rackVoidNote(minute: Int, reason: String, text: String) -> String {
        let why = reason.isEmpty ? "" : "・\(voidReason(reason))"
        let note = text.isEmpty ? "" : "：\(text)"
        return "第 \(minute) 分鐘" + why + note
    }

    /// 月檢視一格讀屏念的：「12月11日 星期五，4 顆」。沒番茄不念數字。
    static func rackDayA11y(_ key: String, beans: Int) -> String {
        dayTitle(key) + (beans > 0 ? "，\(beans) 顆" : "")
    }

    /// 當天面板一列讀屏念的：「08:50，寫稿，25 分，年終回顧第二段，先把這段寫完」；
    /// 作廢是「20:10，作廢，年終回顧・作廢，第 7 分鐘…」。
    static func rackRowA11y(_ item: TimelineItem, name: String) -> String {
        let time = TimeText.hhmm(item.start) + "，"
        guard item.kind == .bean else {
            let line = voidLine(
                minute: item.minute,
                reason: item.reason,
                text: item.text,
                doing: item.doing
            )
            return time + name + "，" + line
        }
        return time + blockA11y(item, name: name)
    }
}
