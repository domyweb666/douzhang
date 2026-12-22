import Foundation

/// 村民出門去的地方。順序就是村民自己挑路時的先後（TripPlan）。
enum TripPlace: String, CaseIterable, Sendable {
    case river, forest, mountain
}

/// 出門帶的一樣工具。順序就是村民自己挑路時的先後。
enum TripTool: String, CaseIterable, Sendable {
    case bare, torch, blade, jar
}

/// 一樣發現：地點、工具、深淺（1 近處、2 深處）固定對一樣，沒有機率。
/// 編號寫進存檔與雲端，像 river-bare-1；定了就不能改。
struct TripFind: Hashable, Sendable {
    static let depths = 1 ... 2

    var place: TripPlace
    var tool: TripTool
    var depth: Int

    /// 全部的發現：照地點、工具、深淺排
    static let all: [TripFind] = TripPlace.allCases.flatMap { place in
        TripTool.allCases.flatMap { tool in
            depths.map { TripFind(place: place, tool: tool, depth: $0) }
        }
    }

    var id: String {
        "\(place.rawValue)-\(tool.rawValue)-\(depth)"
    }
}

extension TripFind {
    /// 不認得的編號（壞檔、比自己新的版本）回 nil。
    init?(id: String) {
        guard let found = TripFind.all.first(where: { $0.id == id }) else { return nil }
        self = found
    }
}

/// 回答提問得到的紀念物，跟發現一樣可以擺出來。rawValue 寫進存檔，定了就不能改。
enum TripKeep: String, CaseIterable, Sendable {
    case carving, drum, bone, chick, feather, basket, headband, cane, seat, riverFlag, mountainFlag
}

/// 可以擺在部落裡的一樣：發現或紀念物。
enum TripItem: Hashable, Identifiable, Sendable {
    case find(TripFind)
    case keep(TripKeep)

    private static let keepHead = "keep-"

    var id: String {
        switch self {
        case let .find(find): find.id
        case let .keep(keep): TripItem.keepHead + keep.rawValue
        }
    }

    init?(id: String) {
        if let find = TripFind(id: id) {
            self = .find(find)
            return
        }
        guard id.hasPrefix(TripItem.keepHead) else { return nil }
        let name = String(id.dropFirst(TripItem.keepHead.count))
        guard let keep = TripKeep(rawValue: name) else { return nil }
        self = .keep(keep)
    }
}

/// 選了一個答案得到什麼。只有這幾種。
enum TripPerk: Equatable, Sendable {
    case tool(TripTool)
    /// 石刀與水罐裡還沒有的那一樣（第 2 題：看第 1 題選了哪個）
    case spareTool
    /// 部落多一個人
    case folk
    case keep(TripKeep)
    /// 見聞錄裡這個地點沒看過的格子，寫出要帶什麼
    case hint(TripPlace)
    /// 日記多一段，數字是題號
    case tale(Int)
}

/// 回答了一題：選了哪個（0 或 1）、什麼時候。
struct TripAnswer: Equatable, Sendable {
    var pick: Int
    var at: Millis
}

/// 要存、要帶出門的：同步、備份、手機上的檔都是這一份。發現不在這裡，發現是從番茄算的。
struct TripSheet: Equatable, Sendable {
    /// 番茄編號（FocusRun.id，收下後就是 Bean.id，作廢是 VoidEntry.id）→ 發現編號
    var orders: [String: String] = [:]
    /// 題號（1 起）→ 答案
    var answers: [Int: TripAnswer] = [:]
    /// 擺出來的（TripItem.id，照順序）與最後一次動的時刻（整毫秒，沒動過是 0）
    var shelf: [String] = []
    var shelfAt: Millis = 0

    var isEmpty: Bool {
        orders.isEmpty && answers.isEmpty && shelf.isEmpty && shelfAt == 0
    }
}

/// 一顆收下之後，那一趟怎麼樣。
enum TripEnd: Equatable, Sendable {
    /// 帶回一樣沒看過的
    case found(TripFind)
    /// 還沒走到：還差幾分鐘、這條路第幾次紮營（1 起）
    case camped(TripFind, left: Double, times: Int)
    /// 走熟了，沒有新東西：times 是第幾次（1 起）
    case familiar(TripPlace, times: Int)
}

/// 最後收下的那顆。key 是那顆的編號；end 是 nil＝那顆沒有出門（以前的番茄、當時部落關著）。
struct TripLast: Equatable, Sendable {
    var key: String
    var time: Millis
    var end: TripEnd?
}

/// 出門這件事畫面要的全部，每次都從番茄、出門紀錄與地塊重新算。
struct TripSnapshot: Equatable, Sendable {
    /// 帶回來的：哪一刻（那顆收下的時刻）
    var found: [TripFind: Millis]
    /// 走到一半的：走了幾分鐘。已經帶回來的不列
    var walked: [TripFind: Double]
    /// 手上有的工具，照 TripTool 的順序
    var tools: [TripTool]
    /// 部落幾個人，不設上限（畫面最多畫 TribeRule.folkMax 個）
    var people: Int
    /// 有的紀念物，照拿到的先後
    var keeps: [TripKeep]
    var hints: Set<TripPlace>
    /// 日記多出來的段落：題號與時刻，照先後
    var tales: [TripTale]
    /// 現在等著問的題號；沒有是 nil
    var ask: Int?
    /// 最後收下的那顆；一顆都沒有是 nil
    var last: TripLast?
    /// 下一趟去哪：使用者選的優先，不行就村民自己挑。全部看完是 nil
    var plan: TripFind?
}

struct TripTale: Equatable, Sendable {
    var ask: Int
    var time: Millis
}
