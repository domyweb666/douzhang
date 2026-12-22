import Foundation

/// 部落第二批的字：半頁「這幾顆番茄蓋的」那一區、讀屏念精怪。寫法與規矩同 WordsTribeUI.swift。
extension WordsTribeUI {
    static let sourcesTitle = "這幾顆番茄蓋的"

    /// 一列右邊：「25 份」。
    static func sourceAmount(_ amount: Int) -> String {
        "\(amount) 份"
    }

    /// 列不完的：「還有 7 顆」。
    static func sourcesMore(_ count: Int) -> String {
        "還有 \(count) 顆"
    }

    /// 一列中間：那顆在做什麼；沒填就是標籤名。
    static func sourceDoing(_ source: TribeSource, tagName: String) -> String {
        source.doing.isEmpty ? tagName : source.doing
    }

    /// 讀屏念一列：「12月21日，寫企劃，25 份」。日期跟日記「發生過的事」同一個寫法。
    static func sourceSpoken(_ source: TribeSource, tagName: String) -> String {
        let day = historyDay(source.time)
        return "\(day)，\(sourceDoing(source, tagName: tagName))，\(sourceAmount(source.amount))"
    }

    /// 讀屏念還在出沒的精怪：「嘰喳鳥，點兩下看說明」。
    static func spiritSpoken(_ kind: TribeSpiritKind) -> String {
        "\(WordsTribe.spiritName(kind))，點兩下看說明"
    }
}
