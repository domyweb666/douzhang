import Foundation

/// 湊出東西才想得到的建築。第一次寫進存檔就不能改 rawValue
enum CraftKind: String, CaseIterable, Sendable {
    case coop, cart, wood, drums, paint, stall, bath, books, sun
}

/// 一次花掉的物資：標籤編號 → 份數。spot 只有客人有（東西放在哪一格）
struct TripBuy: Equatable, Sendable {
    var parts: [String: Int]
    var time: Millis
    var spot: LandSpot?
}

/// 等著的、或留了東西的客人。number 是第幾位（0 起不重來）；who 是 0..<14；isBack＝來過了
struct TripGuest: Hashable, Identifiable, Sendable {
    var number: Int
    var who: Int
    var isBack: Bool

    var id: Int {
        number
    }
}

/// 要拿物資換的一樣。guest 帶 number
enum TripWant: Hashable, Sendable {
    case camp(LandSpot)
    case guest(Int)
    case food
}

/// 固定發現的動靜配得上手上的什麼。none＝有人看過，但手上沒有
enum LandMatch: Equatable, Sendable {
    case with(TripItem)
    case none
}

/// 湊出來了、還沒蓋的一種。need＝還差幾份，0 就能蓋
struct CraftOffer: Equatable, Identifiable {
    var kind: CraftKind
    var cost: Int
    var need: Int

    var id: CraftKind {
        kind
    }
}

/// 日記要的：據點改建、招待客人、拿到客人的東西。蓋了建築在部落史（TribeRaise）裡
enum TripDeed: Equatable, Sendable {
    case raised(LandSpot, level: Int, time: Millis)
    case hosted(TripGuest, time: Millis)
    case brought(TripGuest, time: Millis)

    var time: Millis {
        switch self {
        case let .raised(_, _, time), let .hosted(_, time), let .brought(_, time): time
        }
    }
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
                  CampRule.levels.contains(number) else { return nil }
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
