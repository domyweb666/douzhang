import Foundation

/// 遊戲層的數字（2026-12-20 多米選的那一組；12-22 改成物資進倉庫、自己選蓋什麼）。
enum TribeRule {
    static let minutesPerHour = 60.0
    /// 到每個時代要的總專注時數，跟 TribeEra 的順序對齊
    static let eraHours: [Double] = [0, 20, 80]
    /// 一條線第 1、2、3 棟各要幾份（不是累計）
    static let houseCosts = [300, 900, 2400]
    /// 小東西一律幾份，要付滿
    static let smallCost = 50
    /// 地面格子
    static let gridColumns = 6
    static let gridRows = 4
    /// 石器、農耕、青銅各開幾排，跟 TribeEra 的順序對齊
    static let rowsAtEra = [2, 3, 4]
    /// 村民：1 個起跳，每蓋好幾樣多一個，最多幾個
    static let folkPerDone = 2
    static let folkMax = 6
    /// 物資的上限（壞資料不能讓 Int 轉換當掉）
    static let goodsMax = 1_000_000_000.0
    /// 一天前幾分鐘全額、到幾分鐘為止減半、之後不給
    static let dailyFullMinutes = 360.0
    static let dailyCapMinutes = 600.0
    static let overRate = 0.5
    /// 精怪：一天每種最多算幾次、滿幾次村民學會
    static let spiritPerDay = 2
    static let spiritNeed = 10
    static let historyMax = 30
    /// 點房子看是哪幾顆番茄蓋的：一顆用在這一樣上不到幾份就不列、畫面最多列幾顆
    static let sourceMin = 0.5
    static let sourceShown = 5

    /// 預設標籤是哪位神：照 Words.presetTags 的順序（一般、工作、閱讀、學習、運動）。
    /// 用編號對，名字使用者可能改過。
    static let presetGods: [String: TribeGod] = [
        "t1": .earth,
        "t2": .forge,
        "t3": .wisdom,
        "t4": .stars,
        "t5": .strength,
    ]

    /// 每個時段從幾點開始；23 點到隔天 5 點前是深夜。
    static let partStarts: [(hour: Int, part: DayPart)] = [
        (5, .dawn),
        (8, .morning),
        (12, .afternoon),
        (18, .evening),
        (23, .night),
    ]

    /// 一條線最多幾棟大房子。
    static var tiers: Int {
        houseCosts.count
    }

    /// 一共幾塊地。
    static var plotCount: Int {
        gridColumns * gridRows
    }

    static func god(_ typeId: String) -> TribeGod {
        presetGods[typeId] ?? .nameless
    }

    /// 哪位神的標籤給哪種物資。自訂標籤都是陶土。
    static func goods(_ god: TribeGod) -> TribeGoods {
        switch god {
        case .earth: .grain
        case .forge: .stone
        case .wisdom: .pigment
        case .stars: .wood
        case .strength: .hide
        case .nameless: .clay
        }
    }

    static func part(hour: Int) -> DayPart {
        partStarts.last { $0.hour <= hour }?.part ?? .night
    }

    /// 到這個時代要的總分鐘。
    static func eraMinutes(_ era: TribeEra) -> Double {
        eraHours[era.rawValue] * minutesPerHour
    }

    /// 總專注分鐘到了哪個時代。
    static func era(minutes: Double) -> TribeEra {
        TribeEra.allCases.last { minutes >= eraMinutes($0) } ?? .stone
    }

    /// 一樣東西要幾份。tier 0 是小東西；1...3 是大房子；其他回 nil。
    static func cost(tier: Int) -> Int? {
        if tier == 0 {
            return smallCost
        }
        return houseCosts.indices.contains(tier - 1) ? houseCosts[tier - 1] : nil
    }

    /// 這個時代開了幾排地。
    static func openRows(_ era: TribeEra) -> Int {
        rowsAtEra.indices.contains(era.rawValue) ? rowsAtEra[era.rawValue] : gridRows
    }

    /// 第 row 排（0 起）到哪個時代才開。
    static func eraOpening(row: Int) -> TribeEra {
        TribeEra.allCases.first { openRows($0) > row } ?? .bronze
    }

    /// 分鐘（或份）取整數：無條件捨去；NaN、負的當 0；超過 goodsMax 夾住。
    /// Int(Double) 碰到 NaN 或太大的數會當掉，所以物資的換算都走這裡。
    static func whole(_ value: Double) -> Int {
        guard !value.isNaN, value > 0 else { return 0 }
        return Int(min(value, goodsMax).rounded(.down))
    }

    /// 蓋好 done 樣東西時有幾個村民。
    static func folk(done: Int) -> Int {
        min(folkMax, 1 + max(0, done) / folkPerDone)
    }
}
