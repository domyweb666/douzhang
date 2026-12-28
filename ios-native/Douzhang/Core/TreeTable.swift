import Foundation

/// 六條線每一排的技術給什麼、祭典開哪個畫面，與三顆「合」（照原型 logic.js 的 GODS、JOINS）。
/// 名字與那一句在 Design/WordsTreeNodes.swift，這裡只有規則看的。
enum TreeTable {
    private static let perks: [TribeGod: [TreePerk]] = [
        .earth: [.small(30), .cut(10), .daily(10), .perTrip(3), .swap(2)],
        .forge: [.small(30), .cut(10), .learnHalf, .perTrip(3), .allCut(5)],
        .wisdom: [.small(30), .cut(10), .daily(10), .perTrip(3), .allLearnHalf],
        .stars: [.small(30), .cut(10), .daily(10), .perTrip(3), .allCut(5)],
        .strength: [.small(30), .cut(10), .folk(1), .perTrip(3), .folk(2)],
        .nameless: [.small(30), .cut(10), .daily(10), .perTrip(3), .allSmall(30)],
    ]

    private static let shows: [TribeGod: [TreeShow]] = [
        .earth: [.flowers, .rain, .cheer, .smoke, .visitors],
        .forge: [.bonfire, .smoke, .sparks, .lanterns, .glow],
        .wisdom: [.flags, .fireflies, .birds, .kite, .rainbow],
        .stars: [.stars, .meteor, .aurora, .clouds, .glow],
        .strength: [.dance, .runner, .cheer, .sparks, .flags],
        .nameless: [.flowers, .petals, .fireworks, .fireflies, .lanterns],
    ]

    /// 這位神第 row 排（0 起）的技術；排數不對回 nil。
    static func perk(_ god: TribeGod, row: Int) -> TreePerk? {
        guard let line = perks[god], line.indices.contains(row) else { return nil }
        return line[row]
    }

    /// 這位神第 row 排（0 起）的祭典開哪個畫面。
    static func show(_ god: TribeGod, row: Int) -> TreeShow? {
        guard let line = shows[god], line.indices.contains(row) else { return nil }
        return line[row]
    }

    /// 這一顆給什麼：技術才有；學蓋法、祭典回 nil。
    static func perk(_ node: TreeNode) -> TreePerk? {
        node.branch == .tech ? perk(TribeRule.god(node.typeId), row: node.row) : nil
    }

    /// 這一顆開哪個畫面：祭典才有。
    static func show(_ node: TreeNode) -> TreeShow? {
        node.branch == .rite ? show(TribeRule.god(node.typeId), row: node.row) : nil
    }

    /// 哪幾條線本來開這個畫面（預設標籤的編號，照字排）。
    static func lines(_ show: TreeShow) -> [String] {
        shows.filter { $0.value.contains(show) }.compactMap { presetId($0.key) }.sorted()
    }

    // MARK: 合

    /// 哪兩位神的線要各蓋到第二棟。慶典的無名那一邊收任何一個自訂標籤。
    static func gods(_ kind: TreeJoinKind) -> [TribeGod] {
        switch kind {
        case .plow: [.earth, .forge]
        case .almanac: [.wisdom, .stars]
        case .feast: [.strength, .nameless]
        }
    }

    static func perks(_ kind: TreeJoinKind) -> [TreePerk] {
        switch kind {
        case .plow: [.pairCut(5)]
        case .almanac: [.daily(10)]
        case .feast: [.folk(2)]
        }
    }

    static func show(_ kind: TreeJoinKind) -> TreeShow? {
        kind == .feast ? .fireworks : nil
    }

    /// 這位神的預設標籤編號；無名之神沒有（每個自訂標籤都是）。
    static func presetId(_ god: TribeGod) -> String? {
        TribeRule.presetGods.first { $0.value == god }?.key
    }
}
