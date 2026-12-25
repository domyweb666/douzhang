import Foundation

/// 部落的時代，照總專注時數走。順序就是先後。
enum TribeEra: Int, CaseIterable, Comparable {
    case stone, farming, bronze, iron, city

    static func < (left: TribeEra, right: TribeEra) -> Bool {
        left.rawValue < right.rawValue
    }

    /// 下一個時代；城邦之後還沒有。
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
/// 那一週不到 TribeRule.oracleDetailBeans 趟：bestPart、topGod、topTagName 都是 nil，句子只寫專注多久。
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

/// 部落史：蓋好的一樣。tier 0 是小東西，1 到 5 是那條線的第幾棟；plot 是蓋在第幾塊地。
struct TribeRaise: Equatable {
    var time: Millis
    var typeId: String
    var god: TribeGod
    var tagName: String
    var tier: Int
    var plot: Int
}

/// 部落史的一條：收下一顆、到了新時代、蓋好一樣。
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

    /// 蓋好的帶地塊：小東西可以重複蓋，只有標籤與第幾棟分不開。
    var id: String {
        switch self {
        case let .bean(gift): "bean-\(gift.key)"
        case let .era(era, _): "era-\(era.rawValue)"
        case let .built(raise): "built-\(raise.plot)-\(raise.typeId)-\(raise.tier)"
        }
    }
}

/// 首頁的部落與日記要的全部，每次都從紀錄與地塊重新算。
struct TribeSnapshot: Equatable {
    var era: TribeEra
    var totalHours: Double
    /// 最後一個時代（城邦）之後是 nil
    var hoursToNextEra: Double?
    /// 收過番茄了：有營火、可以蓋
    var hasFire: Bool
    /// 照 settings.types 的順序；刪掉的標籤不列
    var stocks: [TribeStock]
    /// 固定 plotCount 個，照 index
    var plots: [TribePlotState]
    /// 全部可能蓋的，照 stocks 的順序，每條線先大房子（有的話）再小東西。
    /// 下一棟還不會蓋的也在裡面（gate 有值）
    var offers: [TribeOffer]
    var openRows: Int
    var folk: Int
    /// 最後收下的那顆換到什麼；沒有番茄、那個標籤刪掉了是 nil
    var lastGain: TribeGain?
    /// 固定兩個：嘰喳鳥、敲門小鬼
    var spirits: [TribeSpirit]
    /// 上一個完整的週；那週沒番茄是 nil
    var oracle: TribeOracle?
    /// 新的在前，最多 TribeRule.historyMax 條
    var history: [TribeEvent]
    /// 湊出來了、還沒蓋的建築，照價錢。地圖收起來之後掛著的畫面不傳 trip，這裡永遠是空的
    var craftOffers: [CraftOffer] = []
    /// 科技樹現在的樣子
    var tree = TreeShot()
    /// 新手的前兩趟走到哪一步；不用帶路是 nil
    var step: TribeStep?
}
