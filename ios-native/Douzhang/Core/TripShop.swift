import Foundation

/// 用物資換據點、招待、乾糧：現在能不能、要幾份、記在哪個鍵。純函式。
enum TripShop {
    struct Quote: Equatable {
        var key: TripBuyKey
        var cost: Int
        /// 客人的東西放在哪一格
        var spot: LandSpot?
    }

    /// 現在不能買的回 nil。夠不夠付不在這裡看。
    static func quote(_ want: TripWant, _ shot: TripSnapshot) -> Quote? {
        switch want {
        case let .camp(spot):
            guard let level = shot.camps[spot] else { return nil }
            return CampRule.cost(level: level + 1, crafts: shot.crafts).map { cost in
                Quote(key: .camp(spot, level: level + 1), cost: cost)
            }
        case let .guest(number):
            guard let guest = shot.guests.first(where: { $0.number == number }),
                  let spot = place(guest, shot) else { return nil }
            let cost = GuestRule.cost(hosted: shot.hosted, crafts: shot.crafts)
            return Quote(key: .guest(number), cost: cost, spot: spot)
        case .food:
            guard shot.crafts.contains(.stall), !shot.hasFood else { return nil }
            // 照吃掉幾份編號：兩台各買各吃過同一份時，下一份的編號才不會撞到已經吃掉的
            return Quote(key: .food(shot.eaten), cost: FoodRule.cost)
        }
    }

    /// 客人的東西放哪：走開過、上面什麼都沒有的格子。先挑他那種地形，離家最遠的優先。
    static func place(_ guest: TripGuest, _ shot: TripSnapshot) -> LandSpot? {
        let free = shot.open.values
            .filter { !$0.isBase && $0.find == nil && shot.news[$0.spot] == nil }
            .sorted { one, two in
                let near = one.spot.gap(.home)
                let far = two.spot.gap(.home)
                return near == far ? one.spot.isBefore(two.spot) : near > far
            }
        let same = free.first { $0.bio == GuestRule.bio(guest.who) }
        return (same ?? free.first)?.spot
    }
}
