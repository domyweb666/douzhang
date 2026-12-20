import Foundation

/// 遊戲層「神之意志」的用詞：神職、建築、時代、精怪、建議卡、部落史與神諭的句子。
/// 按鈕與標題在 WordsTribeUI.swift。只講看得到的事，不催、不評價、不跟上週比。
enum WordsTribe {
    // MARK: 神職、時代、建築

    static func godName(_ god: TribeGod) -> String {
        switch god {
        case .forge: "鍛造之神"
        case .wisdom: "智慧之神"
        case .stars: "星辰之神"
        case .strength: "力量之神"
        case .earth: "大地之神"
        case .nameless: "無名之神"
        }
    }

    /// 句子裡怎麼叫這位神。無名之神不只一位，後面帶標籤名才分得出來。
    static func godLabel(_ god: TribeGod, tagName: String) -> String {
        god == .nameless ? "\(godName(god))（\(tagName)）" : godName(god)
    }

    static func eraName(_ era: TribeEra) -> String {
        switch era {
        case .stone: "石器時代"
        case .farming: "農耕時代"
        case .bronze: "青銅時代"
        }
    }

    /// 每條線的三棟，照時代排。
    static func buildings(_ god: TribeGod) -> [String] {
        switch god {
        case .forge: ["石斧", "窯", "工坊"]
        case .wisdom: ["壁畫", "結繩記事", "文字石板"]
        case .stars: ["曆法石", "算數板", "觀星台"]
        case .strength: ["狩獵場", "馬廄", "競技場"]
        case .earth: ["農田", "水井", "倉庫"]
        case .nameless: ["小屋", "長屋", "石屋"]
        }
    }

    /// 第幾棟（1 到 3）叫什麼；超出範圍回空字串。
    static func buildingName(_ god: TribeGod, tier: Int) -> String {
        let names = buildings(god)
        return names.indices.contains(tier - 1) ? names[tier - 1] : ""
    }

    // MARK: 時代與每條線的狀態

    /// 離下一個時代還多久。
    static func eraAhead(_ next: TribeEra, hours: Double) -> String {
        "離\(eraName(next))還有 \(Words.duration(hours * TribeRule.minutesPerHour))"
    }

    /// 已經是最後一個時代：不寫還差多少。
    static let eraLast = "之後還有更多時代"

    /// 神力寫整數，不到 1 的零頭不算。
    static func power(_ value: Double) -> String {
        "\(Int(value)) 神力"
    }

    /// 下一棟現在怎樣。差的神力往上取整，才不會寫「還差 0」。
    static func nextLabel(_ next: TribeNext) -> String {
        switch next {
        case .canBuild: "可以蓋了"
        case let .needPower(lack): "還差 \(Int(lack.rounded(.up))) 神力"
        case let .needEra(era): "等\(eraName(era))"
        case .done: "三棟都蓋好了"
        }
    }

    // MARK: 精怪與建議卡

    static func spiritName(_ kind: TribeSpiritKind) -> String {
        switch kind {
        case .chatter: "嘰喳鳥"
        case .knocker: "敲門小鬼"
        }
    }

    /// 精怪是從哪種紀錄來的：沿用計時中記一筆的那兩個名字。
    static func spiritSource(_ kind: TribeSpiritKind) -> String {
        switch kind {
        case .chatter: Words.noteThought
        case .knocker: Words.notePing
        }
    }

    /// 滿了之後精怪換成的那個儀式。
    static func ritualName(_ kind: TribeSpiritKind) -> String {
        switch kind {
        case .chatter: "念頭樹洞"
        case .knocker: "守門人"
        }
    }

    /// 還沒滿：在村子邊緣出沒。
    static func spiritProgress(_ spirit: TribeSpirit) -> String {
        "撐過 \(spirit.count)／\(spirit.need) 次"
    }

    /// 滿了：村民學會了什麼。
    static func ritualLearned(_ kind: TribeSpiritKind) -> String {
        switch kind {
        case .chatter: "村民蓋了念頭樹洞"
        case .knocker: "村民派了守門人"
        }
    }

    /// 建議卡的標題就是那個儀式的名字。
    static func cardTitle(_ kind: TribeSpiritKind) -> String {
        ritualName(kind)
    }

    static func cardBody(_ kind: TribeSpiritKind) -> String {
        switch kind {
        case .chatter: "計時前先花 1 分鐘，把腦中的事倒出來。"
        case .knocker: "開勿擾模式，或在番茄架上標示專注時段。"
        }
    }

    // MARK: 部落史

    /// 部落史的一條。收下的那顆有寫在做什麼才帶那一句。
    static func history(_ event: TribeEvent) -> String {
        switch event {
        case let .bean(gift):
            let head = godLabel(gift.god, tagName: gift.tagName)
            let line = "\(head)收到 \(Words.duration(gift.minutes))"
            return gift.doing.isEmpty ? line : "\(line)：\(gift.doing)"
        case let .era(era, _):
            return "部落進了\(eraName(era))"
        case let .built(raise):
            return "部落有了\(buildingName(raise.god, tier: raise.tier))"
        }
    }

    // MARK: 神諭

    static func partName(_ part: DayPart) -> String {
        switch part {
        case .dawn: "清晨"
        case .morning: "上午"
        case .afternoon: "下午"
        case .evening: "晚上"
        case .night: "深夜"
        }
    }

    /// 神諭講的是哪一週：「12月7日 那週」。
    static func oracleWeek(_ oracle: TribeOracle) -> String {
        Words.weekOf(oracle.weekKey)
    }

    /// 神諭的句子，一句一件事：專注多久與最常在哪個時段、哪位神收到最多。
    static func oracleLines(_ oracle: TribeOracle) -> [String] {
        var first = "你專注了 \(Words.duration(oracle.minutes))"
        if let part = oracle.bestPart {
            first += "，最常在\(partName(part))"
        }
        var lines = [first + "。"]
        if let god = oracle.topGod {
            let name = godLabel(god, tagName: oracle.topTagName ?? "")
            lines.append("\(name)收到最多。")
        }
        return lines
    }

    /// 整段神諭接成一段。
    static func oracle(_ oracle: TribeOracle) -> String {
        oracleWeek(oracle) + "，" + oracleLines(oracle).joined()
    }
}
