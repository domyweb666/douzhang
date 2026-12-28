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

/// 紀念物。圖（PixelArtTrips）與名字（WordsTripFinds）照它查。
enum TripKeep: String, CaseIterable, Sendable {
    case blade, jar, feather, cane, riverFlag, mountainFlag
}

/// 出門紀錄裡的一格。家是 (0,0)，x 往東、y 往南。
struct LandSpot: Hashable, Sendable {
    var x: Int
    var y: Int
}

extension LandSpot {
    /// 存檔與雲端的寫法："-3,4"
    var text: String {
        "\(x),\(y)"
    }

    /// 只收平常的寫法："01,2"、"+1,2" 不收，兩台存出來的字才會一樣。
    init?(_ text: String) {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2, let east = Int(parts[0]), let south = Int(parts[1]) else {
            return nil
        }
        self.init(x: east, y: south)
        guard self.text == text else { return nil }
    }

    /// 座標不是壞資料
    var isInReach: Bool {
        let range = -TripRule.farthest ... TripRule.farthest
        return range.contains(x) && range.contains(y)
    }
}

/// 那張地圖的種子與產生的時刻。
struct LandSeed: Equatable, Sendable {
    var seed: UInt32
    var time: Millis
}

/// 回答了一題：選了哪個（0 或 1）、什麼時候。
struct TripAnswer: Equatable, Sendable {
    var pick: Int
    var time: Millis
}

/// 一趟出發時排好的。
struct TripOrder: Equatable, Sendable {
    /// 0...7 步，一步 1...2 格（第二格是順水多走的）。空的＝沒有地方要走，去搬一趟東西
    var legs: [[LandSpot]]
    /// 這趟抽到的
    var gift: TripFind?
    /// 出發時有沒有石輪
    var wheel = false
    /// 第一格在石頭屋旁邊、有帶乾糧：各多走一格
    var isNear = false
    var hasFood = false
    /// 這趟搬得動幾份
    var haul = 0
    /// 另一隊自己走開的那格
    var team: LandSpot?
}

/// 一次花掉的物資：標籤編號 → 份數。spot 只有客人有（東西放在哪一格）
struct TripBuy: Equatable, Sendable {
    var parts: [String: Int]
    var time: Millis
    var spot: LandSpot?
}

/// TripSheet.buys 的鍵。寫法定了就不能改
enum TripBuyKey: Hashable, Sendable {
    case camp(LandSpot, level: Int)
    case guest(Int)
    case food(Int)

    var text: String {
        switch self {
        case let .camp(spot, level): "camp:\(spot.text):\(level)"
        case let .guest(number): "guest:\(number)"
        case let .food(number): "food:\(number)"
        }
    }

    /// 不是自己寫得出來的寫法回 nil：那是比自己新的版本寫的，留著不算。
    init?(_ text: String) {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false).map { String($0) }
        guard let head = parts.first, let number = parts.last.flatMap({ Int($0) }),
              number >= 0 else { return nil }
        switch (head, parts.count) {
        case ("camp", 3):
            guard let spot = LandSpot(parts[1]), spot.isInReach,
                  TripRule.campLevels.contains(number) else { return nil }
            self = .camp(spot, level: number)
        case ("guest", 2):
            self = .guest(number)
        case ("food", 2):
            self = .food(number)
        default:
            return nil
        }
        guard self.text == text else { return nil }
    }
}

/// 要存、要帶出門的：同步、備份、手機上的檔都是這一份。
/// 12-24 起不再寫新的一趟，以前的照樣讀、照樣帶。
struct TripSheet: Equatable, Sendable {
    /// 沒出過門是 nil
    var land: LandSeed?
    /// 番茄編號（FocusRun.id，收下後就是 Bean.id，作廢是 VoidEntry.id）→ 那趟
    var orders: [String: TripOrder] = [:]
    /// 題號（1 起）→ 答案
    var answers: [Int: TripAnswer] = [:]
    /// 湊成的時刻。鍵是配方的編號；不認得的留著不丟
    var mixes: [String: Millis] = [:]
    /// 用物資換過的。鍵的寫法是 TripBuyKey；不認得的留著不丟
    var buys: [String: TripBuy] = [:]

    var isEmpty: Bool {
        land == nil && orders.isEmpty && answers.isEmpty && mixes.isEmpty && buys.isEmpty
    }
}
