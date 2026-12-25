import Foundation

/// 一顆技術（或「合」）給什麼。數字是幾份、百分之幾、幾個人。
enum TreePerk: Equatable, Sendable {
    /// 小東西變幾份：自己這條線的、所有的
    case small(Int), allSmall(Int)
    /// 房子便宜百分之幾：自己這條線、所有線、「合」的那兩條線
    case cut(Int), allCut(Int), pairCut(Int)
    /// 學蓋法半價：自己這條線、所有線
    case learnHalf, allLearnHalf
    /// 每趟多幾份（用這個標籤專注的）、每天第一趟多幾份
    case perTrip(Int), daily(Int)
    /// 幾份換一份、多幾個村民
    case swap(Int), folk(Int)

    /// 對整個部落的：同一位神同一排只算一次，幾個自訂標籤都學了也不疊。
    var isWide: Bool {
        switch self {
        case .allSmall, .allCut, .allLearnHalf, .daily, .swap, .folk: true
        case .small, .cut, .pairCut, .learnHalf, .perTrip: false
        }
    }
}

/// 祭典開的畫面。rawValue 不進存檔（存的是節點的鍵），畫面的人照名字畫。
enum TreeShow: String, CaseIterable, Sendable {
    case flowers, rain, cheer, smoke, visitors, bonfire, sparks, lanterns, glow, flags, fireflies
    case birds, kite, rainbow, stars, meteor, aurora, clouds, dance, runner, petals, fireworks
}

/// 科技樹的數字（2026-12-23 原型 logic.js 的那一組）。
enum TreeRule {
    /// 第 1 到第 5 排各要幾份。第一棟開局就會蓋，所以學蓋法第一格是 0
    static let learnCosts = [0, 50, 80, 120, 150]
    static let techCosts = [40, 120, 220, 320, 400]
    static let riteCosts = [30, 90, 160, 240, 300]
    /// 「合」一顆幾份，兩邊各付一半
    static let joinCost = 200
    static let joinSides = 2
    /// 兩條線都要蓋好第幾排（0 起）的房子，「合」才開
    static let joinRow = 1
    /// 房子最多便宜百分之幾
    static let cutMost = 30
    static let percent = 100
    /// 小東西最少幾份（讀檔時收的下限）。學了技術是 30；新手第一樣收倉庫有的份數，1 份也收（TribeGuide）
    static let smallLow = 1
    /// 一趟至少幾分鐘才有加成：標籤可以設成 1 分鐘，沒有這一條會變成刷短趟
    static let bonusMinutes = 10.0
    /// 幾份換一份、一次拿幾份、一筆最多拿幾份、最多記幾筆
    static let swapRate = 2
    static let swapLot = 10
    static let swapGot = 1 ... 100_000
    static let swapsMax = 2000
    /// 節點最多記幾筆（一個標籤 14 顆，七十個標籤才會滿）
    static let nodesMax = 1000
    /// 節點的鍵最多幾個字：認得的最長是 "learn:4:" 加 64 字的標籤編號
    static let keyChars = 96

    /// 第幾排，0 起，跟大房子的第幾棟差 1。
    static var rows: Range<Int> {
        0 ..< TribeRule.tiers
    }

    /// 標籤編號收不收：非空、不會太長（跟擺法檔的地塊同一條）。
    static func isTypeId(_ typeId: String) -> Bool {
        !typeId.isEmpty && typeId.count <= Params.cloudTribeIdChars
    }

    /// 一顆的原價；排數不對回 nil。
    static func cost(_ node: TreeNode) -> Int? {
        let line = costs(node.branch)
        return line.indices.contains(node.row) ? line[node.row] : nil
    }

    private static func costs(_ branch: TreeBranch) -> [Int] {
        switch branch {
        case .learn: learnCosts
        case .tech: techCosts
        case .rite: riteCosts
        }
    }

    static func cost(_ key: TreeKey) -> Int? {
        switch key {
        case let .node(node): cost(node)
        case .join: joinCost
        }
    }

    /// 便宜百分之幾之後的價錢：整數算，無條件進位；折扣夾在 0 到 cutMost。
    static func cut(_ base: Int, by rate: Int) -> Int {
        let kept = percent - min(max(rate, 0), cutMost)
        return (base * kept + percent - 1) / percent
    }

    /// 半價：無條件進位。
    static func half(_ base: Int) -> Int {
        (base + 1) / 2
    }

    /// 地塊上記的價錢收多少：大房子最便宜到七折、最貴是原價；小東西是 smallLow 到原價。
    static func costRange(tier: Int) -> ClosedRange<Int>? {
        guard let base = TribeRule.cost(tier: tier) else { return nil }
        let low = tier == 0 ? min(smallLow, base) : cut(base, by: cutMost)
        return low ... base
    }

    /// 這一刻的整毫秒；不在收的範圍內（NaN、無限大）回 nil。
    static func stamp(_ now: Millis) -> Int? {
        guard Params.cloudTimes.contains(now) else { return nil }
        return Int(exactly: now.rounded(.down))
    }
}
