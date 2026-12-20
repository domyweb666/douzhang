import Foundation

/// 部落頁的按鈕與標題。神職、建築、精怪、神諭與部落史的句子在 WordsTribe.swift。
/// 一樣只講看得到的事：不催、不寫還沒有的數字（神力還沒有就整段不寫）。
enum WordsTribeUI {
    /// 頁面標題、設定那一列、入口小圓鈕的讀屏標籤都是這兩個字
    static let title = "部落"
    static let linesTitle = "神職"
    static let spiritsTitle = "精怪"
    static let oracleTitle = "神諭"
    static let historyTitle = "部落史"
    /// 還沒收過番茄時，部落史那張卡裡的一句
    static let historyEmpty = "收下第一顆番茄，這裡就會有第一筆。"
    /// 學會儀式之後，卡片上那一行可以點的字
    static let cardOpen = "看建議"
    /// 還沒看過的神諭、建議卡旁邊的小字
    static let fresh = "新的"

    /// 「蓋」的鈕：帶著要蓋的那一棟，「蓋水井」。
    static func build(_ name: String) -> String {
        "蓋\(name)"
    }

    /// 這條線累計的神力；不到 1 點就不寫。
    static func powerText(_ line: TribeLine) -> String? {
        line.power >= 1 ? WordsTribe.power(line.power) : nil
    }

    /// 下一棟叫什麼、現在怎樣：「窯：還差 280 神力」。三棟都蓋了只剩那一句。
    static func nextLine(_ line: TribeLine) -> String {
        let label = WordsTribe.nextLabel(line.next)
        let name = WordsTribe.buildingName(line.god, tier: line.built + 1)
        return name.isEmpty ? label : "\(name)：\(label)"
    }

    /// 讀屏念一條線：神職、標籤、神力、蓋好了哪幾棟、下一棟現在怎樣。
    static func lineSpoken(_ line: TribeLine) -> String {
        var parts = [WordsTribe.godName(line.god), line.tagName]
        if let power = powerText(line) {
            parts.append(power)
        }
        let done = WordsTribe.buildings(line.god).prefix(line.built)
        if !done.isEmpty, line.next != .done {
            parts.append("蓋好了" + done.joined(separator: "、"))
        }
        parts.append(nextLine(line))
        return parts.joined(separator: "，")
    }

    /// 還在出沒的精怪那一行：「冒出念頭・撐過 3／10 次」。
    static func spiritLine(_ spirit: TribeSpirit) -> String {
        "\(WordsTribe.spiritSource(spirit.kind))・\(WordsTribe.spiritProgress(spirit))"
    }

    /// 部落史每一條前面的日期：「12月20日」。
    static func historyDay(_ time: Millis) -> String {
        Words.monthDay(Store.dayKey(time))
    }
}
