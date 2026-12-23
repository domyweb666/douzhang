import Foundation

/// 樹上每一顆的名字與那一句用處：技術 30 顆、祭典 30 顆、「合」3 顆。
/// 房子的名字照舊在 WordsTribe.buildings。名字照多米玩過的原型（CC-科技樹/logic.js），
/// 原型寫「番茄」的地方照 app 現在的說法寫「趟」。份數、幾成從規則帶進來，不寫在字裡。
enum WordsTreeNodes {
    // MARK: 名字

    /// 每條線的五顆技術，照排（由上到下）。
    static func techs(_ god: TribeGod) -> [String] {
        switch god {
        case .earth: ["輪耕", "引水", "存糧", "磨麵", "以物易物"]
        case .forge: ["磨利", "燒窯", "模具", "鼓風", "精鋼"]
        case .wisdom: ["調色", "記事", "講古", "抄寫", "藏書"]
        case .stars: ["劈柴", "曆法", "晨星", "算數", "天文"]
        case .strength: ["鞣皮", "圍獵", "壯丁", "操練", "凱旋"]
        case .nameless: ["揉土", "夯土", "炊煙", "燒瓦", "巧手"]
        }
    }

    /// 每條線的五顆祭典，照排。
    static func rites(_ god: TribeGod) -> [String] {
        switch god {
        case .earth: ["播種祭", "祈雨", "豐收祭", "麵包節", "趕集"]
        case .forge: ["打火石", "開窯", "打鐵聲", "鑄鐘", "熔爐之夜"]
        case .wisdom: ["彩繪", "說書夜", "放鳥", "放風箏", "開館"]
        case .stars: ["數星星", "流星", "觀星夜", "看雲", "點燈"]
        case .strength: ["戰舞", "賽跑", "競技", "擊鼓", "遊行"]
        case .nameless: ["種花", "喬遷", "上樑", "守夜", "塔頂點燈"]
        }
    }

    static func joinName(_ kind: TreeJoinKind) -> String {
        switch kind {
        case .plow: "犁"
        case .almanac: "曆書"
        case .feast: "慶典"
        }
    }

    /// 某一欄第幾排（0 起）叫什麼；超出範圍回空字串。
    static func name(_ branch: TreeBranch, god: TribeGod, row: Int) -> String {
        let names: [String] = switch branch {
        case .learn: WordsTribe.buildings(god)
        case .tech: techs(god)
        case .rite: rites(god)
        }
        return names.indices.contains(row) ? names[row] : ""
    }

    /// 自訂標籤都是無名之神那一條線（TribeRule.god）。
    static func name(_ node: TreeNode) -> String {
        name(node.branch, god: TribeRule.god(node.typeId), row: node.row)
    }

    /// 這一棟蓋好之後開出什麼：同一排的技術、祭典，還有下一棟的蓋法（最後一棟沒有）。
    static func opened(_ god: TribeGod, row: Int) -> [String] {
        let next = name(.learn, god: god, row: row + 1)
        let side = [name(.tech, god: god, row: row), name(.rite, god: god, row: row)]
        return (next.isEmpty ? side : side + ["\(next)的蓋法"]).filter { !$0.isEmpty }
    }

    // MARK: 技術的那一句

    /// 只對自己這條線的四種寫在這裡，對整個部落的在 wide。
    static func perk(_ perk: TreePerk, god: TribeGod, tagName: String) -> String {
        let own = WordsTribe.godName(god)
        return switch perk {
        case let .small(cost): "\(WordsTribe.smallName(god))只要 \(cost) 份"
        case let .cut(percent): "\(own)的房子便宜\(share(percent))"
        case .learnHalf: "\(own)這條線學蓋法半價"
        case let .perTrip(count): "用「\(tagName)」專注，每趟多 \(count) 份"
        default: wide(perk)
        }
    }

    private static func wide(_ perk: TreePerk) -> String {
        switch perk {
        case let .allSmall(cost): "所有小東西只要 \(cost) 份"
        case let .allCut(percent): "所有線的房子再便宜\(share(percent))"
        case .allLearnHalf: "所有線學蓋法半價"
        case let .daily(count): "每天第一趟多 \(count) 份"
        case let .swap(rate): "物資 \(rate) 份可以換別種 1 份"
        case let .folk(count): "多\(people(count))個村民"
        default: ""
        }
    }

    /// 百分之幾寫成幾成：10 是一成、5 是半成。
    static func share(_ percent: Int) -> String {
        let tens = ["一成", "兩成", "三成"]
        if percent == 5 {
            return "半成"
        }
        let index = percent / 10 - 1
        return percent % 10 == 0 && tens.indices.contains(index) ? tens[index] : "\(percent)%"
    }

    private static func people(_ count: Int) -> String {
        let few = ["一", "兩", "三"]
        return few.indices.contains(count - 1) ? few[count - 1] : " \(count) "
    }

    // MARK: 祭典的那一句（部落多一種畫面，不影響數字）

    private static let shows: [TreeShow: String] = [
        .flowers: "地上長出小花",
        .rain: "部落偶爾下一陣雨",
        .cheer: "村民不時舉手歡呼",
        .visitors: "多兩個外地人來逛",
        .bonfire: "營火燒得更旺",
        .sparks: "部落裡不時迸出火星",
        .lanterns: "部落邊掛起一排燈籠",
        .flags: "部落邊插上彩旗",
        .fireflies: "地上飄著螢火",
        .birds: "天上有鳥飛過",
        .kite: "天上多一只風箏",
        .rainbow: "天邊掛一道彩虹",
        .stars: "天上有星星在閃",
        .meteor: "不時劃過一顆流星",
        .aurora: "天頂多一道極光",
        .clouds: "多兩朵雲慢慢飄",
        .dance: "村民不時跳起來",
        .runner: "有人在部落裡跑來跑去",
        .petals: "天上飄下花瓣",
        .fireworks: "蓋好房子時放煙火",
    ]

    /// 冒煙、發亮只畫在這條線的房子上，句子帶神名；其他是整個部落的。
    static func show(_ show: TreeShow, god: TribeGod) -> String {
        let own = WordsTribe.godName(god)
        return switch show {
        case .smoke: "\(own)的房子冒煙"
        case .glow: "\(own)的房子發亮"
        default: shows[show] ?? ""
        }
    }

    // MARK: 「合」的那一句

    static func joinLine(_ kind: TreeJoinKind) -> String {
        switch kind {
        case .plow:
            let pair = "\(WordsTribe.godName(.earth))與\(WordsTribe.godName(.forge))"
            return "\(pair)的房子再便宜\(share(5))"
        case .almanac:
            return "每天第一趟再多 10 份"
        case .feast:
            return "多\(people(2))個村民，\(shows[.fireworks] ?? "")"
        }
    }
}
