import Foundation

/// 遊戲層「神之意志」的用詞：神職、物資、建築與小東西、時代、精怪、建議卡、部落發生過的事與神諭的句子。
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

    static func eraName(_ era: TribeEra) -> String {
        switch era {
        case .stone: "石器時代"
        case .farming: "農耕時代"
        case .bronze: "青銅時代"
        case .iron: "鐵器時代"
        case .city: "城邦時代"
        }
    }

    /// 每條線的五棟，照蓋的順序排（由小到大）。
    static func buildings(_ god: TribeGod) -> [String] {
        switch god {
        case .forge: ["石斧", "窯", "工坊", "鐵匠鋪", "大熔爐"]
        case .wisdom: ["壁畫", "結繩記事", "文字石板", "抄書房", "圖書館"]
        case .stars: ["曆法石", "算數板", "觀星台", "渾天儀", "天文塔"]
        case .strength: ["狩獵場", "馬廄", "競技場", "武器庫", "凱旋門"]
        case .earth: ["農田", "水井", "倉庫", "水車磨坊", "市集"]
        case .nameless: ["小屋", "長屋", "石屋", "瓦房", "塔樓"]
        }
    }

    /// 第幾棟（1 起，到這條線的最後一棟）叫什麼；超出範圍回空字串。
    static func buildingName(_ god: TribeGod, tier: Int) -> String {
        let names = buildings(god)
        return names.indices.contains(tier - 1) ? names[tier - 1] : ""
    }

    /// 每位神的標籤給的物資。
    static func goodsName(_ goods: TribeGoods) -> String {
        switch goods {
        case .grain: "穀子"
        case .stone: "石頭"
        case .pigment: "顏料"
        case .wood: "木頭"
        case .hide: "獸皮"
        case .clay: "陶土"
        }
    }

    /// 每條線的小東西：可以重複蓋，一次付滿。
    static func smallName(_ god: TribeGod) -> String {
        switch god {
        case .earth: "麥田"
        case .forge: "石堆"
        case .wisdom: "圖騰"
        case .stars: "柴堆"
        case .strength: "皮帳"
        case .nameless: "陶罐"
        }
    }

    /// 地上一樣東西的名字：tier 0 是小東西，1 以上是那條線的第幾棟；超出範圍回空字串。
    static func thingName(_ god: TribeGod, tier: Int) -> String {
        tier == 0 ? smallName(god) : buildingName(god, tier: tier)
    }

    // MARK: 時代

    /// 離下一個時代還多久。
    static func eraAhead(_ next: TribeEra, hours: Double) -> String {
        "離\(eraName(next))還有 \(Words.duration(hours * TribeRule.minutesPerHour))"
    }

    /// 已經是最後一個時代：不寫還差多少。
    static let eraLast = "之後還有更多時代"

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

    /// 還沒滿：在部落邊緣出沒。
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
        case .knocker: "開勿擾模式，或在行事曆上標出專注時段。"
        }
    }

    // MARK: 發生過的事

    /// 發生過的一件事。收下的那顆有寫在做什麼才帶那一句。
    static func history(_ event: TribeEvent) -> String {
        switch event {
        case let .bean(gift):
            let line = "\(gift.tagName) \(Words.duration(gift.minutes))"
            return gift.doing.isEmpty ? line : "\(line)：\(gift.doing)"
        case let .era(era, _):
            return "部落進了\(eraName(era))"
        case let .built(raise):
            let name = raise.craft.map { WordsSpend.name($0) }
                ?? thingName(raise.god, tier: raise.tier)
            return "\(name)蓋好了"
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

    /// 神諭的句子，一句一件事：專注多久與最常在哪個時段（W-1）、哪個標籤最多（W-2）。
    /// 那一週不到 5 趟（TribeRule.oracleDetailBeans）時段與標籤是 nil：只剩「你專注了 1 小時 40 分。」
    static func oracleLines(_ oracle: TribeOracle) -> [String] {
        var first = "你專注了 \(Words.duration(oracle.minutes))"
        if let part = oracle.bestPart {
            first += "，最常在\(partName(part))"
        }
        var lines = [first + "。"]
        if let name = oracle.topTagName {
            lines.append("\(name)花的時間最多。")
        }
        return lines
    }

    /// 整段神諭接成一段。
    static func oracle(_ oracle: TribeOracle) -> String {
        oracleWeek(oracle) + "，" + oracleLines(oracle).joined()
    }
}
