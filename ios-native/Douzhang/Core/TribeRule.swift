import Foundation

/// 遊戲層的數字（2026-12-20 多米選的那一組；12-22 改成物資進倉庫、自己選蓋什麼）。
enum TribeRule {
    static let minutesPerHour = 60.0
    /// 到每個時代要的總專注時數，跟 TribeEra 的順序對齊
    static let eraHours: [Double] = [0, 20, 80, 200, 500]
    /// 一條線第 1 到第 5 棟各要幾份（不是累計）。第一棟 12-23 從 300 降到 100；
    /// 12-24 加科技樹，後四棟從 900／2400／4800／9600 降成現在這組（學蓋法另外算，TreeRule）。
    /// 地塊只記付了幾份，價錢每次從這裡拿：以前多付的由 TribeLand.clean 夾掉，自己回到餘額
    static let houseCosts = [100, 300, 600, 900, 1200]
    /// 小東西一律幾份，要付滿
    static let smallCost = 50
    /// 地面格子。前四排（編號 0...23）是 1.1.0 (119) 以前就有的，後兩排是鐵器、城邦開的
    static let gridColumns = 6
    static let gridRows = 6
    /// 石器、農耕、青銅、鐵器、城邦各開幾排，跟 TribeEra 的順序對齊
    static let rowsAtEra = [2, 3, 4, 5, 6]
    /// 小東西每幾樣多一個人；畫面最多畫幾個村民
    static let folkPerSmall = 2
    static let folkMax = 8
    /// 畫面上的村民：蓋好的每幾樣多一個（大房子、小東西都算）
    static let folkPerBuilt = 2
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
    /// 神諭：上一週收下的滿幾趟才寫時段與哪個標籤最多，不到只寫專注多久（.analytics/05 的 M13）
    static let oracleDetailBeans = 5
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
        let hours = eraHours.indices.contains(era.rawValue) ? eraHours[era.rawValue] : .infinity
        return hours * minutesPerHour
    }

    /// 總專注分鐘到了哪個時代。
    static func era(minutes: Double) -> TribeEra {
        TribeEra.allCases.last { minutes >= eraMinutes($0) } ?? .stone
    }

    /// 一樣東西要幾份。tier 0 是小東西；1...tiers 是大房子；其他回 nil。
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

    /// 第 row 排（0 起）到哪個時代才開；找不到回最後一個時代。
    static func eraOpening(row: Int) -> TribeEra {
        TribeEra.allCases.first { openRows($0) > row } ?? TribeEra.allCases.last ?? .stone
    }

    /// 分鐘（或份）取整數：無條件捨去；NaN、負的當 0；超過 goodsMax 夾住。
    /// Int(Double) 碰到 NaN 或太大的數會當掉，所以物資的換算都走這裡。
    static func whole(_ value: Double) -> Int {
        guard !value.isNaN, value > 0 else { return 0 }
        return Int(min(value, goodsMax).rounded(.down))
    }

    /// 部落幾個人：一個起跳，小東西每兩樣多一個，大房子第幾棟就帶幾個人來。
    /// built 是蓋好的每一樣各是第幾棟（0 是小東西）。不設上限：去深處看的是真的人數。
    /// 12-24 起只有沒掛的地圖（第二隊、搬運）用這個；畫面上的村民數看 TribeLand.folk。
    static func people(built: [Int]) -> Int {
        let smalls = built.filter { $0 == 0 }.count
        let brought = built.filter { $0 > 0 }.reduce(0, +)
        return 1 + smalls / folkPerSmall + brought
    }
}

/// 畫面上排幾排。地面的高度不變，排數變多時一排變矮，所以不是每個人都看到全部的排。
extension TribeRule {
    /// 畫面最少排幾排（還沒到青銅的人看到的跟以前一樣）
    static let shownRowsMin = 4

    /// 這個時代畫面上排幾排：開了的那幾排再多一排（下一個時代要開的），
    /// 至少 shownRowsMin、最多 gridRows。
    static func shownRows(_ era: TribeEra) -> Int {
        min(gridRows, max(shownRowsMin, openRows(era) + 1))
    }
}
