import Foundation

/// 部落的時代，照總專注時數走。順序就是先後。
enum TribeEra: Int, CaseIterable, Comparable {
    case stone, farming, bronze

    static func < (left: TribeEra, right: TribeEra) -> Bool {
        left.rawValue < right.rawValue
    }

    /// 下一個時代；青銅之後還沒有。
    var next: TribeEra? {
        TribeEra(rawValue: rawValue + 1)
    }
}

/// 神職：五個預設標籤各一位，自訂的標籤都是無名之神。
enum TribeGod: String, CaseIterable {
    case forge, wisdom, stars, strength, earth, nameless
}

/// 精怪：嘰喳鳥（冒出念頭）、敲門小鬼（有人找）。
enum TribeSpiritKind: String, CaseIterable {
    case chatter, knocker
}

/// 一天裡的時段，神諭講「最常在哪個時段專注」用。界線在 TribeRule.partStarts。
enum DayPart: String, CaseIterable {
    case dawn, morning, afternoon, evening, night
}

/// 一條線的下一棟現在怎樣：可以蓋、還差多少神力、等哪個時代、三棟都蓋完。
enum TribeNext: Equatable {
    case canBuild
    case needPower(Double)
    case needEra(TribeEra)
    case done
}

/// 一個標籤一條線。power 是累計到多少，蓋了不會少。
struct TribeLine: Equatable, Identifiable {
    var id: String
    var god: TribeGod
    var tagName: String
    var color: TomatoColor
    var power: Double
    var built: Int
    var next: TribeNext
}

/// 一種精怪的進度。count 最多數到 need；learned＝村民學會那個儀式了。
struct TribeSpirit: Equatable, Identifiable {
    var kind: TribeSpiritKind
    var count: Int
    var need: Int
    var learned: Bool

    var id: TribeSpiritKind {
        kind
    }
}

/// 上一個完整的週（週一到週日）。weekKey 是那週週一的日期鍵。
/// topTagName 是花最多時間那個標籤的名字：無名之神不只一位，句子要靠它分。
struct TribeOracle: Equatable {
    var weekKey: String
    var minutes: Double
    var bestPart: DayPart?
    var topGod: TribeGod?
    var topTagName: String?
}

/// 部落史：收下的一顆。key 是那顆自己的編號（很舊的資料沒有，用收下時刻補）。
struct TribeGift: Equatable {
    var time: Millis
    var key: String
    var typeId: String
    var god: TribeGod
    var tagName: String
    var minutes: Double
    var doing: String
}

/// 部落史：蓋好的一棟。tier 是那條線的第幾棟（1 到 3）。
struct TribeRaise: Equatable {
    var time: Millis
    var typeId: String
    var god: TribeGod
    var tagName: String
    var tier: Int
}

/// 部落史的一條：收下一顆、到了新時代、蓋好一棟。
enum TribeEvent: Equatable, Identifiable {
    case bean(TribeGift)
    case era(TribeEra, time: Millis)
    case built(TribeRaise)

    var time: Millis {
        switch self {
        case let .bean(gift): gift.time
        case let .era(_, time): time
        case let .built(raise): raise.time
        }
    }

    var id: String {
        switch self {
        case let .bean(gift): "bean-\(gift.key)"
        case let .era(era, _): "era-\(era.rawValue)"
        case let .built(raise): "built-\(raise.typeId)-\(raise.tier)"
        }
    }
}

/// 部落頁要的全部，每次都從紀錄重新算。
struct TribeSnapshot: Equatable {
    var era: TribeEra
    var totalHours: Double
    /// 青銅之後是 nil
    var hoursToNextEra: Double?
    /// 照設定裡標籤的順序
    var lines: [TribeLine]
    /// 固定兩個：嘰喳鳥、敲門小鬼
    var spirits: [TribeSpirit]
    /// 上一個完整的週；那週沒番茄是 nil
    var oracle: TribeOracle?
    /// 新的在前，最多 TribeRule.historyMax 條
    var history: [TribeEvent]
}

/// 遊戲層的數字（2026-12-20 多米選的那一組）。
enum TribeRule {
    static let minutesPerHour = 60.0
    /// 到每個時代要的總專注時數，跟 TribeEra 的順序對齊
    static let eraHours: [Double] = [0, 20, 80]
    /// 一條線第 1、2、3 棟要累計到多少神力（300、再 900、再 2400）
    static let buildCosts: [Double] = [300, 1200, 3600]
    /// 一天前幾分鐘全額、到幾分鐘為止減半、之後不給
    static let dailyFullMinutes = 360.0
    static let dailyCapMinutes = 600.0
    static let overRate = 0.5
    /// 精怪：一天每種最多算幾次、滿幾次村民學會
    static let spiritPerDay = 2
    static let spiritNeed = 10
    static let historyMax = 30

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

    /// 一條線最多幾棟。
    static var tiers: Int {
        buildCosts.count
    }

    static func god(_ typeId: String) -> TribeGod {
        presetGods[typeId] ?? .nameless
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
}
