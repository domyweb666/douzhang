import Foundation

/// 點過的技術、祭典與「合」加起來給什麼。只看 TreeLog 裡有沒有那一顆：
/// 房子後來拆了、標籤刪掉了都照算（付過了不沒收）。每趟多的、每天第一趟的要看時刻，在 TreeGain.swift。
struct TreeEffects: Equatable {
    /// 自己這條線的：標籤編號 → 那條線點過的技術
    private var own: [String: [TreePerk]] = [:]
    /// 整個部落的。同一位神同一排只收一次
    private var wide: [TreePerk] = []
    private var joins: Set<TreeJoinKind> = []
    /// 開著的畫面；值是點過那顆祭典的標籤編號，照字排
    private(set) var shows: [TreeShow: [String]] = [:]
    /// 讓人能換物資的那一顆（以物易物）
    private(set) var swapNode: TreeNode?

    /// 鍵照字的先後走：幾個自訂標籤點了同一顆時，每台挑到的都是同一個。
    init(_ log: TreeLog) {
        var seen: Set<String> = []
        for text in log.nodes.keys.sorted(by: { SyncJoin.precedes($0, $1) }) {
            switch TreeKey(text) {
            case let .node(node)?: add(node, seen: &seen)
            case let .join(kind)?: add(kind)
            case nil: continue
            }
        }
        shows = shows.mapValues { ids in ids.sorted { SyncJoin.precedes($0, $1) } }
    }

    private mutating func add(_ node: TreeNode, seen: inout Set<String>) {
        if let show = TreeTable.show(node) {
            shows[show, default: []].append(node.typeId)
        }
        guard let perk = TreeTable.perk(node) else { return }
        guard perk.isWide else {
            own[node.typeId, default: []].append(perk)
            return
        }
        let god = TribeRule.god(node.typeId)
        guard seen.insert("\(god.rawValue)-\(node.row)").inserted else { return }
        wide.append(perk)
        if case .swap = perk {
            swapNode = node
        }
    }

    private mutating func add(_ kind: TreeJoinKind) {
        joins.insert(kind)
        if let show = TreeTable.show(kind) {
            // 「合」不屬於哪一條線：只要有這個鍵，畫面就開
            shows[show, default: []] += []
        }
    }

    // MARK: 加起來

    /// 這條線的房子便宜百分之幾：自己的、所有線的、「合」的，夾在 cutMost。
    func cut(_ typeId: String) -> Int {
        let god = TribeRule.god(typeId)
        var rate = 0
        for case let .cut(more) in own[typeId] ?? [] {
            rate += more
        }
        for case let .allCut(more) in wide {
            rate += more
        }
        for kind in TreeJoinKind.allCases where joins.contains(kind) {
            guard TreeTable.gods(kind).contains(god) else { continue }
            for case let .pairCut(more) in TreeTable.perks(kind) {
                rate += more
            }
        }
        return min(TreeRule.cutMost, rate)
    }

    /// 這條線的小東西現在幾份。
    func small(_ typeId: String) -> Int {
        var cost = TribeRule.smallCost
        for case let .small(less) in own[typeId] ?? [] {
            cost = min(cost, less)
        }
        for case let .allSmall(less) in wide {
            cost = min(cost, less)
        }
        return cost
    }

    /// 這條線學蓋法半價。自己的與所有線的不疊。
    func hasLearnHalf(_ typeId: String) -> Bool {
        (own[typeId] ?? []).contains(.learnHalf) || wide.contains(.allLearnHalf)
    }

    /// 幾份換一份；還沒學會以物易物是 nil。
    var swapRate: Int? {
        for case let .swap(rate) in wide {
            return rate
        }
        return nil
    }

    /// 技術與「合」多帶來幾個村民。
    var folk: Int {
        var more = 0
        for case let .folk(count) in wide {
            more += count
        }
        for kind in joins {
            for case let .folk(count) in TreeTable.perks(kind) {
                more += count
            }
        }
        return more
    }

    // MARK: 價錢

    /// 現在蓋這一樣要幾份。tier 0 是小東西；第幾棟不對回 nil。
    func buildCost(_ typeId: String, tier: Int) -> Int? {
        guard let base = TribeRule.cost(tier: tier) else { return nil }
        return tier == 0 ? small(typeId) : TreeRule.cut(base, by: cut(typeId))
    }

    /// 現在點這一顆要幾份：學蓋法看半價，技術與祭典是原價。
    func cost(_ node: TreeNode) -> Int? {
        guard let base = TreeRule.cost(node) else { return nil }
        let isHalf = node.branch == .learn && hasLearnHalf(node.typeId)
        return isHalf ? TreeRule.half(base) : base
    }
}
