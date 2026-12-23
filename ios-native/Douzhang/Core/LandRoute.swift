import Foundation

/// 湊出來的東西與答案給的本事，走路時用得到的那幾樣。
struct LandGear: Equatable {
    var wheel = false
    var boat = false
    /// 動靜多看得到幾格
    var sight = 0
    /// 這幾種地形固定的發現，不管多遠都看得到動靜
    var reveals: Set<TripPlace> = []
    /// 多了幾個人
    var folk = 0

    init(made: Set<MixKind> = [], hints: Set<TripPlace> = []) {
        reveals = hints
        for recipe in MixRule.all where made.contains(recipe.made) {
            add(recipe.effect)
        }
    }

    private mutating func add(_ effect: MixEffect?) {
        switch effect {
        case .wheel: wheel = true
        case .boat: boat = true
        case .sight: sight += 1
        case .folk: folk += 1
        case let .reveal(place): reveals.insert(place)
        case nil: break
        }
    }
}

/// 往哪走、看得到什麼。
extension LandWalk {
    /// 現在看得到的動靜。
    func signs(_ gear: LandGear) -> [LandSpot: LandSign] {
        var seen: [LandSpot: LandSign] = [:]
        for (spot, tile) in map.tiles where open[spot] == nil {
            guard let sign = LandMaker.sign(tile.kind) else { continue }
            if isRevealed(tile, gear) || isNear(spot, reach: LandRule.sight + gear.sight) {
                seen[spot] = sign
            }
        }
        return seen
    }

    private func isRevealed(_ tile: LandTile, _ gear: LandGear) -> Bool {
        guard case .find = tile.kind, let place = tile.bio.place else { return false }
        return gear.reveals.contains(place)
    }

    private func isNear(_ spot: LandSpot, reach: Int) -> Bool {
        spot.gap(.home) <= reach || open.values.contains { stop in
            spot.gap(stop.spot) <= reach + (stop.isBase ? LandRule.tentSight : 0)
        }
    }

    /// 還走得過去的目標；走到了、不在地圖上的是 nil。
    func usable(_ target: LandSpot?) -> LandSpot? {
        guard let target, target != .home, open[target] == nil,
              map.tiles[target] != nil else { return nil }
        return target
    }

    /// 有目標：離它最近的邊緣，一樣近就離上次停的地方近的。沒有亂數，畫面也用它先講下一格。
    func next(to target: LandSpot) -> LandSpot? {
        edge.sorted { $0.isBefore($1) }.min { one, two in
            score(one, [target]) < score(two, [target])
        }
    }

    /// 沒有目標：往看得到的動靜或腳印指的地方；都沒有就從上次停的附近隨便挑。
    func wander(
        _ gear: LandGear,
        using dice: inout some RandomNumberGenerator
    ) -> LandSpot? {
        let goals = pointed.union(signs(gear).keys)
        var best: (score: Int, spot: LandSpot)?
        // 先排過再擲：同一個種子才擲得出一樣的路
        for spot in edge.sorted(by: { $0.isBefore($1) }) {
            // 放大一百倍再加零到三格的亂數
            let total = score(spot, goals) * 100 + Int.random(in: 0 ..< 300, using: &dice)
            if total < best?.score ?? Int.max {
                best = (total, spot)
            }
        }
        return best?.spot
    }

    private func score(_ spot: LandSpot, _ goals: Set<LandSpot>) -> Int {
        let far = goals.map { spot.gap($0) }.min() ?? 0
        return far * 10 + spot.gap(stand)
    }

    /// 順水：旁邊還沒開的河邊格挑一格。
    func downstream(
        from spot: LandSpot,
        using dice: inout some RandomNumberGenerator
    ) -> LandSpot? {
        spot.around
            .filter { edge.contains($0) && map.tiles[$0]?.bio == .river }
            .randomElement(using: &dice)
    }
}
