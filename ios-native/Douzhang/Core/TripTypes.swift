import Foundation

/// 找得到東西的三種地形。順序就是發現編號排的先後。
enum TripPlace: String, CaseIterable, Sendable {
    case river, forest, mountain
}

/// 一樣發現：哪個地點的第幾樣（1 起）。
/// 編號寫進存檔與雲端，像 river-1；定了就不能改。
struct TripFind: Hashable, Sendable {
    static let numbers = 1 ... 8

    var place: TripPlace
    var number: Int

    /// 全部的發現：照地點、第幾樣排
    static let all: [TripFind] = TripPlace.allCases.flatMap { place in
        numbers.map { TripFind(place: place, number: $0) }
    }

    var id: String {
        "\(place.rawValue)-\(number)"
    }
}

extension TripFind {
    /// 不認得的編號（壞檔、比自己新的版本）回 nil。
    init?(id: String) {
        guard let found = TripFind.all.first(where: { $0.id == id }) else { return nil }
        self = found
    }
}

/// 回答提問得到的紀念物。rawValue 寫進存檔，定了就不能改。
enum TripKeep: String, CaseIterable, Sendable {
    case blade, jar, feather, cane, riverFlag, mountainFlag
}

/// 手上的一樣東西，都可以拿來湊。
enum TripItem: Hashable, Identifiable, Sendable {
    /// 營火，一開始就有
    case fire
    case find(TripFind)
    case keep(TripKeep)
    case made(MixKind)

    var id: String {
        switch self {
        case .fire: "fire"
        case let .find(find): find.id
        case let .keep(keep): "keep-\(keep.rawValue)"
        case let .made(kind): "mix-\(kind.rawValue)"
        }
    }
}

/// 選了一個答案得到什麼。只有這幾種。
enum TripPerk: Equatable, Sendable {
    /// 部落多一個人
    case folk
    case keep(TripKeep)
    /// 這種地形固定的發現，不管多遠都看得到動靜
    case hint(TripPlace)
    /// 日記多一段，數字是題號
    case tale(Int)
}

/// 回答了一題：選了哪個（0 或 1）、什麼時候。
struct TripAnswer: Equatable, Sendable {
    var pick: Int
    var time: Millis
}

/// 一趟出發時排好的。收下時照實際分鐘走前面幾步，延長、重開 app、換手機結果都一樣。
struct TripOrder: Equatable, Sendable {
    /// 1...5 步，一步 1...2 格（第二格是順水多走的）
    var legs: [[LandSpot]]
    /// 這趟抽到的。收下之前畫面不准講
    var gift: TripFind?
    /// 出發時有沒有石輪
    var wheel = false
}

/// 要存、要帶出門的：同步、備份、手機上的檔都是這一份。
/// 走開哪些格、帶回什麼不在這裡，那些是從番茄算的。
struct TripSheet: Equatable, Sendable {
    /// 還沒出過門是 nil
    var land: LandSeed?
    /// 番茄編號（FocusRun.id，收下後就是 Bean.id，作廢是 VoidEntry.id）→ 那趟
    var orders: [String: TripOrder] = [:]
    /// 題號（1 起）→ 答案
    var answers: [Int: TripAnswer] = [:]
    /// 湊成的時刻。鍵是 MixKind.rawValue；不認得的（比自己新的版本）留著不丟
    var mixes: [String: Millis] = [:]

    var isEmpty: Bool {
        land == nil && orders.isEmpty && answers.isEmpty && mixes.isEmpty
    }
}

/// 收下之後那一趟怎麼樣。
enum TripEnd: Equatable, Sendable {
    /// 照順序走開的格子。空的＝走的都是另一台走過的
    case walked([LandStop])
    /// 不到十分鐘，在門口紮營：留到下一趟的分鐘
    case camped(minutes: Double)
}

/// 最後收下的那顆。end 是 nil＝那顆沒有出門（以前的番茄、部落關著、地圖走完了）。
struct TripLast: Equatable, Sendable {
    var key: String
    var time: Millis
    var end: TripEnd?
}

struct TripTale: Equatable, Sendable {
    var ask: Int
    var time: Millis
}

/// 地圖這件事畫面要的全部，每次都從番茄、出門紀錄與地塊重新算。
/// 正在路上的那趟會去哪、抽到什麼不在這裡面。
struct TripSnapshot: Equatable, Sendable {
    var map: LandMap
    /// 走開的格子，不含家
    var open: [LandSpot: LandStop]
    /// 跟走開的格子（含家）相鄰、還沒開的
    var edge: Set<LandSpot>
    /// 現在看得到的動靜
    var signs: [LandSpot: LandSign]
    /// 走了幾趟（收下、有走格的）
    var trips: Int
    /// 最後走到哪；還沒出過門是家
    var stand: LandSpot
    /// 使用者選的那格；走到了、已經開了就是 nil
    var target: LandSpot?
    /// 有選的話，下一趟的第一格與總共還要走幾格
    var next: LandSpot?
    var far: Int?
    /// 地圖全部走完了
    var isDone: Bool
    /// 帶回來的：哪一刻
    var found: [TripFind: Millis]
    var made: [MixKind: Millis]
    /// 手上有的，營火在最前，照拿到的先後
    var items: [TripItem]
    /// 最後一趟之後才到手的（那趟帶回來的、之後回答與湊到的）
    var fresh: Set<TripItem>
    /// 部落幾個人，不設上限（畫面最多畫 TribeRule.folkMax 個）
    var people: Int
    /// 日記多出來的段落，照先後
    var tales: [TripTale]
    /// 現在等著問的題號；沒有是 nil
    var ask: Int?
    var last: TripLast?
}
