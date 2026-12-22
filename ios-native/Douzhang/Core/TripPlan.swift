import Foundation

/// 每個地點現在的樣子。抽到哪一樣不寫在這裡：收下之前畫面不能知道。
struct TripRoads: Equatable, Sendable {
    /// 還有東西可帶的地點，照 TripPlace 的順序
    var open: [TripPlace] = []
    /// 有走到一半的：還要走幾分鐘。作廢的一顆可能走過頭，那就是 0，下一顆不管多短都會到
    var left: [TripPlace: Double] = [:]

    /// 下一趟：選的地點還有東西就去那裡；沒選、或那裡暫時沒有新東西，就讓他們自己挑，
    /// 走到一半的先接著走（剩最少的先）。都沒有東西可帶是 nil。
    func next(_ chosen: TripPlace?) -> TripNext? {
        if let chosen, open.contains(chosen) {
            return TripNext(place: chosen, left: left[chosen])
        }
        guard !open.isEmpty else { return nil }
        let halfway = open.filter { left[$0] != nil }.stableSorted { left[$0] ?? 0 }.first
        return TripNext(place: halfway, left: halfway.flatMap { left[$0] })
    }
}

/// 抽籤：帶回了什麼、走到一半的、幾個人，決定這一趟帶什麼回來。純函式，亂數從外面給。
struct TripPlan {
    private let found: Set<TripFind>
    private let walked: [TripFind: Double]
    private let people: Int

    init(_ walk: TripWalk, people: Int) {
        found = Set(walk.found.keys)
        walked = walk.walked
        self.people = people
    }

    var roads: TripRoads {
        var roads = TripRoads()
        for place in TripPlace.allCases {
            if let find = halfway(place) {
                roads.left[place] = left(find)
                roads.open.append(place)
            } else if !pool(place).isEmpty {
                roads.open.append(place)
            }
        }
        return roads
    }

    /// 走到一半的接著走，不重抽；不然從池子裡抽，每一樣機會一樣大。
    func draw(
        _ chosen: TripPlace?,
        using dice: inout some RandomNumberGenerator
    ) -> TripFind? {
        let map = roads
        guard let next = map.next(chosen),
              let place = next.place ?? map.open.randomElement(using: &dice) else { return nil }
        return halfway(place) ?? pool(place).randomElement(using: &dice)
    }

    /// 這個地點抽得到的：還沒帶回來、人也夠多。照編號排，同一個亂數種子才抽得出一樣的。
    private func pool(_ place: TripPlace) -> [TripFind] {
        TripFind.all.filter { find in
            find.place == place && !found.contains(find) && people >= TripRule.people(for: find)
        }
    }

    /// 走到一半的那一樣；兩台一起用時可能有好幾樣，走剩最少的。
    /// 不看人數：已經在路上了，拆了房子也讓他們走完。
    private func halfway(_ place: TripPlace) -> TripFind? {
        TripFind.all.filter { $0.place == place && walked[$0] != nil }
            .stableSorted { left($0) }
            .first
    }

    private func left(_ find: TripFind) -> Double {
        max(0, TripRule.minutes(find.place) - walked[find, default: 0])
    }
}

extension TripSnapshot {
    /// 這個地點還有幾樣沒看過，連人不夠多還抽不到的也算。
    func unseen(_ place: TripPlace) -> Int {
        unseenFinds(place).count
    }

    /// 還有東西要人夠多才抽得到：還差幾個人。沒有這種東西、人已經夠了都是 0。
    func peopleShort(_ place: TripPlace) -> Int {
        let need = unseenFinds(place).map { TripRule.people(for: $0) }.max() ?? 0
        return max(0, need - people)
    }

    private func unseenFinds(_ place: TripPlace) -> [TripFind] {
        TripFind.all.filter { $0.place == place && found[$0] == nil }
    }
}
