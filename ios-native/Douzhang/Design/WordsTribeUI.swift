import Foundation

/// 村子頁、日記與休息畫面那張卡的按鈕與標題。神職、建築、精怪、神諭與發生過的事的句子在 WordsTribe.swift。
/// 一樣只講看得到的事：不催、不寫還沒有的數字。
enum WordsTribeUI {
    /// 頁面標題、設定那一列、入口小圓鈕的讀屏標籤都是這兩個字
    static let title = "村子"
    static let diary = "日記"
    static let siteTitle = "正在蓋"
    static let full = "蓋滿了"
    static let startFirst = "開始第一顆"
    static let startNext = "開始下一顆"
    static let goVillage = "去村子"
    /// 還沒收過番茄時，村子頁那張卡
    static let noFire = "這裡還沒有火。收下第一顆番茄，村民就點得起來。"
    static let fireLit = "村民點起了營火"
    static let fireWhy = "你專注，他們就有力氣蓋房子。"
    /// 一天專注超過上限，這顆沒有再蓋上去
    static let dayFull = "今天的份已經蓋完了"
    static let spiritsTitle = "精怪"
    static let oracleTitle = "神諭"
    static let historyTitle = "發生過的事"
    /// 還沒收過番茄時，日記那張卡裡的一句
    static let historyEmpty = "收下第一顆番茄，這裡就會有第一筆。"
    /// 學會儀式之後，卡片上那一行可以點的字
    static let cardOpen = "看建議"
    /// 還沒看過的神諭、建議卡旁邊的小字
    static let fresh = "新的"

    // MARK: 正在蓋的那一棟

    /// 「工作的石斧」。
    static func siteName(_ line: TribeLine) -> String {
        "\(line.tagName)的\(building(line))"
    }

    /// 「50 / 300 分鐘」，滿了寫「蓋滿了」。不到一分鐘的零頭不算。
    static func siteAmount(_ line: TribeLine) -> String {
        line.next == .canBuild ? full : "\(Int(line.have)) / \(Int(line.cost)) 分鐘"
    }

    /// 點開看到的那一段：哪位神管、還要多久。差的分鐘往上取整，才不會寫「再 0 分鐘」。
    static func siteDetail(_ line: TribeLine) -> String {
        let god = "\(WordsTribe.godName(line.god))管這一棟。"
        guard case let .needPower(lack) = line.next else { return god + full + "。" }
        return god + "再專注 \(Int(lack.rounded(.up))) 分鐘，就會蓋好。"
    }

    static func siteSpoken(_ line: TribeLine) -> String {
        "\(siteTitle)\(siteName(line))，\(siteAmount(line))"
    }

    static func allDone(_ line: TribeLine) -> String {
        "\(line.tagName)的三棟都蓋好了。換個標籤，會蓋別的。"
    }

    /// 蓋滿之後那顆鈕：「石斧蓋好了」。
    static func finish(_ line: TribeLine) -> String {
        "\(building(line))蓋好了"
    }

    private static func building(_ line: TribeLine) -> String {
        WordsTribe.buildingName(line.god, tier: line.tier)
    }

    // MARK: 休息畫面那張卡

    /// 剛收下的這顆做了什麼。raised：這次休息裡已經去村子把它蓋好了。
    static func rise(_ step: TribeStep, raised: Bool) -> String {
        let line = step.line
        if raised {
            return finish(line)
        }
        if step.isFirst {
            return fireLit
        }
        let head = "\(line.tagName) \(Words.duration(step.minutes))"
        if line.next == .done {
            return "\(head)，三棟都蓋好了"
        }
        if line.next == .canBuild {
            return "\(head)，\(building(line))\(full)"
        }
        return step.gain > 0 ? "\(head)，\(building(line))又蓋高了一點" : "\(head)，\(dayFull)"
    }

    // MARK: 日記

    static func total(hours: Double) -> String {
        "一共專注 \(Words.duration(hours * TribeRule.minutesPerHour))"
    }

    /// 還在出沒的精怪那一行：「冒出念頭・撐過 3／10 次」。
    static func spiritLine(_ spirit: TribeSpirit) -> String {
        "\(WordsTribe.spiritSource(spirit.kind))・\(WordsTribe.spiritProgress(spirit))"
    }

    /// 每一件事前面的日期：「12月20日」。
    static func historyDay(_ time: Millis) -> String {
        Words.monthDay(Store.dayKey(time))
    }
}
