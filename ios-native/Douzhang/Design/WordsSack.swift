import Foundation

/// 開包（KK-開包規格第 7.1 節）的字：面板、休息那一行、讀屏、稀有的東西的名字與那一句。
/// 等級只會多給：不寫安慰、不寫可惜，C 就是照實。
enum WordsSack {
    // MARK: 面板

    static let rare = "稀有的東西"
    static let tech = "技術給的"

    /// 第一行：「工作 45 分，村民扛回一包」
    static func title(tag: String, minutes: Double) -> String {
        "\(tag) \(Words.duration(minutes))，村民扛回一包"
    }

    /// 保底那一行後面的字：「這趟 45 分」
    static func base(minutes: Double) -> String {
        "這趟 \(Words.duration(minutes))"
    }

    /// 多帶那一行後面的字：「B 級多帶的」
    static func extra(_ grade: SackGrade) -> String {
        "\(level(grade))多帶的"
    }

    static func plus(_ amount: Int) -> String {
        "+\(amount)"
    }

    /// 四格等級下面的字
    static func note(_ grade: SackGrade) -> String {
        switch grade {
        case .c: "照實"
        case .b: "多兩成"
        case .a: "多五成"
        case .s: "多一倍＋稀有"
        }
    }

    // MARK: 休息那一行、讀屏

    /// 「A 級　石頭 +81（多帶 23 份、技術給 13 份）」。沒有包的趟是空的（WordsTribeUI.gain 不會問到）
    static func line(_ gain: TribeGain) -> String {
        guard let sack = gain.sack else { return "" }
        var parts: [String] = []
        if sack.extra > 0 {
            parts.append("多帶 \(sack.extra) 份")
        }
        if gain.bonus > 0 {
            parts.append("技術給 \(gain.bonus) 份")
        }
        let more = parts.isEmpty ? "" : "（\(parts.joined(separator: "、"))）"
        let got = "\(WordsTribe.goodsName(gain.goods)) \(plus(gain.amount))"
        let found = sack.rare.map { "，還帶回\(name($0))" } ?? ""
        return "\(level(sack.grade))　\(got)\(more)\(found)"
    }

    /// 念的那一句：「A 級，石頭 45 份，技術給 13 份，多帶 23 份。」
    static func spoken(_ gain: TribeGain) -> String {
        guard let sack = gain.sack else { return "" }
        let base = max(0, gain.amount - gain.bonus - sack.extra)
        var parts = [level(sack.grade), "\(WordsTribe.goodsName(gain.goods)) \(base) 份"]
        if gain.bonus > 0 {
            parts.append("技術給 \(gain.bonus) 份")
        }
        if sack.extra > 0 {
            parts.append("多帶 \(sack.extra) 份")
        }
        if let rare = sack.rare {
            parts.append("還帶回\(name(rare))")
        }
        return parts.joined(separator: "，") + "。"
    }

    /// 日記念一趟時接在份數後面：「，A 級，多帶 23 份」
    static func tail(_ sack: SackOpen) -> String {
        "，" + level(sack.grade) + (sack.extra > 0 ? "，多帶 \(sack.extra) 份" : "")
    }

    /// 日記那一趟下面多的一行：「帶回野莓。吃了一路，帶回來的只剩半籃。」
    static func brought(_ rare: SackRare) -> String {
        "帶回\(name(rare))。\(story(rare))"
    }

    /// 「A 級」
    static func level(_ grade: SackGrade) -> String {
        switch grade {
        case .c: "C 級"
        case .b: "B 級"
        case .a: "A 級"
        case .s: "S 級"
        }
    }

    // MARK: 稀有的東西

    static func name(_ rare: SackRare) -> String {
        rares[rare]?.name ?? ""
    }

    static func story(_ rare: SackRare) -> String {
        rares[rare]?.story ?? ""
    }

    /// 從 WordsTripFinds.swift 抄過來的，一字不差（測試查）
    private static let rares: [SackRare: (name: String, story: String)] = [
        .berries: ("野莓", "吃了一路，帶回來的只剩半籃。"),
        .dog: ("會認路的狗", "牠走前面，回頭看他們跟上了沒。"),
        .blueStone: ("藍色的石頭", "敲開外面那層灰的，裡面是天的顏色。"),
        .flute: ("蘆葦笛", "削了七根，只有一根會響。"),
        .honey: ("蜂蜜", "被叮了十一下，每個人都說值得。"),
        .plume: ("一根大羽毛", "比人還高。沒有人想等那隻鳥回來。"),
        .glowfish: ("夜光魚", "火把一靠近，整條河都亮起來。"),
        .fawn: ("口渴的小鹿", "喝完水就睡在罐子旁邊。"),
        .iceFlower: ("冰裡的花", "整塊鑿下來，一路捧著跑回家。"),
        .blade: ("石刀", "磨了兩天，第一刀先切了一顆果子。"),
        .water: ("甜水", "同一條河，只有那一段是甜的。"),
        .nest: ("空鳥巢", "太大了，兩個人才抬得動。"),
        .roundStone: ("圓得過頭的石頭", "推了一下午，還是沒人想到要做什麼。"),
        .jar: ("水罐", "捏歪了一邊，倒水剛好順手。"),
        .frog: ("三條腿的蛙", "牠跳得比四條腿的還遠。"),
        .snow: ("山頂的雪", "到家只剩水，他們還是每個人喝了一口。"),
        .feather: ("鳥羽毛", "蛋放回去的隔天，掉在他們家門口。"),
        .crab: ("會夾人的老蟹", "三個人被夾，最後是牠自己跟回來的。"),
        .handprint: ("牆上的手印", "比過了，跟他們的手一樣大。"),
        .cane: ("手杖", "上山用了一次，下山說不用扶了。"),
        .catfish: ("小鯰魚", "本來要煮，後來大家幫牠取了名字。"),
        .hotSpring: ("溫泉水", "還沒到家就有人把腳伸進去了。"),
        .riverFlag: ("河紋旗", "風一吹，上面的河就像在流。"),
        .mountainFlag: ("山紋旗", "掛得很高，走遠了也看得到家在哪。"),
    ]
}
