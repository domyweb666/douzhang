import Foundation

// 部落接上地圖的數字。玩法在 .vibe/update-feel-1220/BB-部落接上地圖規格.md。

/// 一種建築：湊出什麼才想得到、幾份、帶幾個人來
private struct CraftPlan {
    var source: MixKind
    var cost: Int
    var folk: Int
}

extension CraftKind {
    /// 地塊的標籤編號那一欄寫 "craft-<編號>"。標籤編號都是 t 開頭，不會撞
    private static let head = "craft-"

    private var plan: CraftPlan {
        switch self {
        case .coop: CraftPlan(source: .chick, cost: 80, folk: 1)
        case .cart: CraftPlan(source: .wheel, cost: 120, folk: 1)
        case .wood: CraftPlan(source: .carving, cost: 150, folk: 1)
        case .drums: CraftPlan(source: .drum, cost: 150, folk: 1)
        case .paint: CraftPlan(source: .mural, cost: 200, folk: 1)
        case .stall: CraftPlan(source: .market, cost: 200, folk: 1)
        case .bath: CraftPlan(source: .fountain, cost: 300, folk: 3)
        case .books: CraftPlan(source: .scriptorium, cost: 500, folk: 2)
        case .sun: CraftPlan(source: .sunstone, cost: 600, folk: 2)
        }
    }

    var source: MixKind {
        plan.source
    }

    var cost: Int {
        plan.cost
    }

    var folk: Int {
        plan.folk
    }

    var typeId: String {
        CraftKind.head + rawValue
    }

    init?(typeId: String) {
        guard typeId.hasPrefix(CraftKind.head) else { return nil }
        self.init(rawValue: String(typeId.dropFirst(CraftKind.head.count)))
    }

    /// 是建築，但可能是比自己新的版本才有的
    static func isCraft(typeId: String) -> Bool {
        typeId.hasPrefix(head)
    }
}

/// 據點：帳篷 0、草屋 1、石頭屋 2。
enum CampRule {
    /// 改得成的
    static let levels = 1 ... 2
    /// 草屋起動靜多看幾格
    static let sight = 1
    /// 草屋起，幾格內的動靜說得出配什麼
    static let talk = 4
    /// 這趟第一格離石頭屋幾格以內多走一格
    static let near = 3
    private static let costs = [75, 150]
    /// 那個據點一共多幾個人
    private static let folks = [0, 1, 3]

    /// level 是要改成的 1、2；其他回 nil。
    static func cost(level: Int, crafts: Set<CraftKind>) -> Int? {
        guard levels.contains(level) else { return nil }
        return cut(costs[level - 1], crafts: crafts)
    }

    static func folk(level: Int) -> Int {
        folks.indices.contains(level) ? folks[level] : 0
    }

    /// 木工棚打八折，無條件進位
    static func cut(_ cost: Int, crafts: Set<CraftKind>) -> Int {
        crafts.contains(.wood) ? (cost * 4 + 4) / 5 : cost
    }
}

/// 客人：一共幾位、誰先來、要幾份、什麼時候到。
enum GuestRule {
    static let count = 14
    private static let costFirst = 80
    private static let costStep = 10
    private static let costMax = 200
    /// 跟產生地圖的骰子錯開，跟原型同一個數
    private static let salt: UInt32 = 77
    /// 每位客人的東西在哪種地形，照原型 GUEST 的順序
    private static let lands: [LandBio: [Int]] = [
        .meadow: [3, 7, 13],
        .river: [2, 8, 12],
        .forest: [1, 6, 9, 10],
        .mountain: [0, 4, 5, 11],
    ]

    /// hosted 是招待過幾位。
    static func cost(hosted: Int, crafts: Set<CraftKind>) -> Int {
        // 先夾再乘：壞檔的數字不能溢位
        let times = min(max(hosted, 0), costMax)
        return CampRule.cut(min(costMax, costFirst + times * costStep), crafts: crafts)
    }

    static func bio(_ who: Int) -> LandBio {
        lands.first { $0.value.contains(who) }?.key ?? .meadow
    }

    /// 要再走幾趟才來下一位；看太陽的高台早一趟
    static func gap(_ crafts: Set<CraftKind>) -> Int {
        crafts.contains(.sun) ? 2 : 3
    }

    static func seats(_ crafts: Set<CraftKind>) -> Int {
        crafts.contains(.books) ? 2 : 1
    }

    /// 這張地圖的客人先後：照種子洗牌，每台一樣
    static func order(seed: UInt32) -> [Int] {
        var dice = LandDice(seed: seed &+ salt)
        let rolls = (0 ..< count).map { (roll: dice.next(), who: $0) }
        let sorted = rolls.sorted { one, two in
            one.roll == two.roll ? one.who < two.who : one.roll < two.roll
        }
        return sorted.map(\.who)
    }

    static func guest(_ number: Int, order: [Int]) -> TripGuest {
        TripGuest(number: number, who: order[number % order.count], isBack: number >= count)
    }
}

/// 乾糧：一次只能帶一份。
enum FoodRule {
    static let cost = 50
}

/// 人多的好處：多一隊自己走開一格、多搬物資。
enum CrewRule {
    /// 讀檔時一趟最多收幾份
    static let haulMax = 500
    private static let cartHaul = 5
    private static let crewSize = 10
    private static let crewHaul = 5
    /// 幾個人起、每幾趟多一隊；人多的在前
    private static let teams = [
        (people: 20, every: 1),
        (people: 10, every: 2),
        (people: 5, every: 3),
    ]

    /// 這一趟搬得動幾份
    static func haul(people: Int, crafts: Set<CraftKind>) -> Int {
        let cart = crafts.contains(.cart) ? cartHaul : 0
        return min(haulMax, cart + max(0, people) / crewSize * crewHaul)
    }

    /// 第 trip 趟（1 起）有沒有多一隊
    static func hasTeam(people: Int, trip: Int) -> Bool {
        guard let every = teams.first(where: { people >= $0.people })?.every else { return false }
        return trip % every == 0
    }

    /// 奇數趟的那一隊叫第三隊，滿 20 人才會有。出門紀錄沒寫人數，從搬得動幾份看得出來：
    /// 不到 10 人最多 5 份，10 到 19 人只有偶數趟才有隊伍
    static func isThird(trip: Int, haul: Int) -> Bool {
        trip % 2 == 1 && haul >= 2 * crewHaul
    }
}
