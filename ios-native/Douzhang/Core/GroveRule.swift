import Foundation

/// 一棵樹的規則（LL 規格第 1 節）。純函式，只讀不寫；參考答案是 LL-一棵樹/logic.js。
enum Grove {
    /// 換物資的那兩欄：新的寫物資名，以前的寫標籤編號，兩種都認。
    static func goods(word: String) -> TribeGoods {
        TribeGoods(rawValue: word) ?? goods(typeId: word)
    }

    static func goods(typeId: String) -> TribeGoods {
        TribeRule.goods(TribeRule.god(typeId))
    }

    /// 哪位神的物資。
    static func god(_ goods: TribeGoods) -> TribeGod {
        GroveTable.gods.first { TribeRule.goods($0) == goods } ?? .nameless
    }

    /// 每一個 S 級除了小東西再給一種還沒有的祭典畫面：照 TreeShow 的順序，跳過以前買過的，
    /// 給完就沒有。第 K 個 S 拿第 K 個；owned 是以前點過的祭典開的畫面。
    static func gifts(stars: Int, owned: Set<TreeShow>) -> [TreeShow] {
        Array(TreeShow.allCases.filter { !owned.contains($0) }.prefix(max(0, stars)))
    }

    /// 開著的畫面：以前買過的，加上 S 級給的。冒煙、發亮要說是哪幾條線的房子。
    static func shows(_ sacks: SackHauls, tree: TreeLog) -> [TreeShow: [String]] {
        var shows = TreeEffects(tree).shows
        for show in gifts(stars: sacks.rares.count, owned: Set(shows.keys)) {
            shows[show] = TreeTable.lines(show)
        }
        return shows
    }

    /// 最後那一個 S 級多給的畫面；都有了是 nil。
    static func lastGift(_ sacks: SackHauls, tree: TreeLog) -> TreeShow? {
        let stars = sacks.rares.count
        let found = gifts(stars: stars, owned: Set(TreeEffects(tree).shows.keys))
        return stars > 0 && found.count == stars ? found.last : nil
    }
}

/// 地上蓋好了什麼、在蓋什麼、開到第幾排，與蓋好的加起來給什麼。
struct GroveLand {
    /// 三十樣裡蓋好的 → 蓋好的時刻
    private(set) var built: [GroveItem: Millis] = [:]
    /// 以前的工地：照它自己的價錢、只收它自己那一種
    private(set) var sites: [GroveItem: TribePlot] = [:]
    /// 樹開到第幾排（1...5）
    private(set) var openRows = 1
    /// 蓋好的加起來給的；每一趟多的要看時刻，在 GroveHaul
    private(set) var folk = 0
    private(set) var swapRate: Int?
    private var smalls: [TribeGoods: Int] = [:]
    private var allSmall = TribeRule.smallCost
    private var cuts: [TribeGoods: Int] = [:]
    private var allCut = 0

    /// plots 是清理過的（GroveItem.clean）。
    init(plots: [Int: TribePlot], tree: TreeLog) {
        for plot in plots.values {
            // 以前蓋過第幾排，那一排就開著：自訂標籤的舊房子也算
            if plot.item == nil {
                openRows = max(openRows, plot.tier)
            }
            guard let item = GroveItem(plot: plot) else { continue }
            if plot.item != nil || TribeLand.isDone(plot) {
                built[item] = plot.doneAt ?? plot.startedAt
            } else {
                sites[item] = plot
            }
        }
        openRows = min(TribeRule.tiers, max(openRows, builtRows, learnedRows(tree)))
        for item in built.keys {
            for perk in GroveTable.perks(item) {
                add(perk)
            }
        }
        if swapRate == nil, hasLearnedSwap(tree) {
            swapRate = TreeRule.swapRate
        }
    }

    /// 上一排蓋好 openAt 樣，下一排就開。
    private var builtRows: Int {
        (1 ..< TribeRule.tiers).last { tier in
            built.keys.filter { $0.tier == tier }.count >= GroveTable.openAt
        }.map { $0 + 1 } ?? 1
    }

    /// 以前學過第幾排的蓋法，那一排就開著。
    private func learnedRows(_ tree: TreeLog) -> Int {
        tree.nodes.keys.reduce(1) { most, text in
            guard case let .node(node)? = TreeKey(text), node.branch == .learn else { return most }
            return max(most, node.row + 1)
        }
    }

    private func hasLearnedSwap(_ tree: TreeLog) -> Bool {
        tree.nodes.keys.contains { text in
            guard case let .node(node)? = TreeKey(text),
                  case .swap? = TreeTable.perk(node) else { return false }
            return true
        }
    }

    private mutating func add(_ perk: GrovePerk) {
        switch perk {
        case let .small(goods, cost): smalls[goods] = cost
        case let .allSmall(cost): allSmall = min(allSmall, cost)
        case let .cut(goods, rate): cuts[goods, default: 0] += rate
        case let .allCut(rate): allCut += rate
        case let .folk(count): folk += count
        case let .swap(rate): swapRate = rate
        case .daily, .perTrip: break
        }
    }
}

extension GroveLand {
    /// 現在新蓋這一樣要幾份：每種物資各打各的折，最多三成。
    func price(_ item: GroveItem) -> [TribeGoods: Int] {
        guard item.tier > 0 else {
            let goods = TribeRule.goods(item.god)
            return [goods: min(allSmall, smalls[goods] ?? TribeRule.smallCost)]
        }
        var price: [TribeGoods: Int] = [:]
        for (goods, base) in item.base {
            price[goods] = TreeRule.cut(base, by: allCut + (cuts[goods] ?? 0))
        }
        return price
    }

    /// 這一樣現在還要付什麼：工地是它還沒付完的，蓋好的沒有。
    func need(_ item: GroveItem) -> [TribeGoods: Int] {
        if built[item] != nil {
            return [:]
        }
        guard let site = sites[item] else { return price(item) }
        let cost = TribeLand.price(site) ?? 0
        return [Grove.goods(typeId: site.typeId): max(0, cost - site.paid)]
    }

    /// 地開幾排：時代給的與樹開到的再多一排，取大的。只看時代會蓋得起、卻沒有地。
    func landRows(_ era: TribeEra) -> Int {
        max(TribeRule.openRows(era), min(TribeRule.gridRows, openRows + 1))
    }
}
