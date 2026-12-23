import Foundation

/// 客人說的那一格：東西還沒拿回來。
struct LandNews: Equatable {
    var guest: TripGuest
    var spot: LandSpot
    /// 招待的時刻
    var time: Millis
}

/// 據點改建過的一次。
struct CampRaise: Equatable {
    var spot: LandSpot
    var level: Int
    var time: Millis
}

/// 把 TripSheet.buys 攤開：據點蓋到哪、招待過誰、買過幾份乾糧、一共花了多少。
/// 不認得的鍵不算，連花費也不算（寧可少收）。
struct TripLedger {
    /// 照時刻排
    private(set) var raises: [CampRaise] = []
    /// 照招待的先後
    private(set) var hosts: [LandNews] = []
    /// 買到第幾份（0 起）；沒買過是 -1
    private(set) var lastFood = -1
    private(set) var spent: [String: Int] = [:]

    init(_ buys: [String: TripBuy], seed: UInt32) {
        guard !buys.isEmpty else { return }
        let order = GuestRule.order(seed: seed)
        for (text, buy) in buys {
            guard let key = TripBuyKey(text) else { continue }
            switch key {
            case let .camp(spot, level):
                raises.append(CampRaise(spot: spot, level: level, time: buy.time))
            case let .guest(number):
                guard let spot = buy.spot else { continue }
                let guest = GuestRule.guest(number, order: order)
                hosts.append(LandNews(guest: guest, spot: spot, time: buy.time))
            case let .food(number):
                lastFood = max(lastFood, number)
            }
            for (typeId, amount) in buy.parts {
                spent[typeId, default: 0] += amount
            }
        }
        // 字典翻出來的先後每次不同，同一刻的要另外分出先後
        hosts.sort { one, two in
            one.time == two.time ? one.guest.number < two.guest.number : one.time < two.time
        }
        raises.sort { one, two in
            if one.time != two.time {
                return one.time < two.time
            }
            return one.spot == two.spot ? one.level < two.level : one.spot.isBefore(two.spot)
        }
    }

    /// 家與走到的平地各蓋到第幾級。格子蓋回霧的先不算，回來又會出現。
    func camps(_ open: [LandSpot: LandStop]) -> [LandSpot: Int] {
        var levels: [LandSpot: Int] = [.home: 0]
        for stop in open.values where stop.isBase {
            levels[stop.spot] = 0
        }
        for raise in raises {
            guard let level = levels[raise.spot] else { continue }
            levels[raise.spot] = max(level, raise.level)
        }
        return levels
    }
}
