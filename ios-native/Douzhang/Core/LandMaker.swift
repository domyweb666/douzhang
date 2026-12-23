import Foundation

/// 從種子產生地圖。已經出貨的地區，這裡的規則永遠不改：改了，別人走過的地方會換成別的東西。
/// 照原型 logic.js 的 tryWorld 寫，擲骰子的先後也算在規則裡，不能調動。
enum LandMaker {
    /// 固定在格子上的十樣，與在霧裡的動靜。其餘十四樣是出發時抽的
    static let fixed: [TripFind: LandSign] = [
        TripFind(place: .river, number: 2): .glow,
        TripFind(place: .river, number: 5): .sound,
        TripFind(place: .river, number: 6): .shadow,
        LandMaker.traveler: .smoke,
        TripFind(place: .forest, number: 3): .shadow,
        TripFind(place: .forest, number: 6): .glow,
        TripFind(place: .forest, number: 7): .sound,
        TripFind(place: .mountain, number: 1): .shadow,
        TripFind(place: .mountain, number: 6): .sound,
        TripFind(place: .mountain, number: 8): .smoke,
    ]
    /// 迷路的旅人，固定在家旁邊：跟營火湊得起來，第一趟走到那格也有東西可湊
    static let traveler = TripFind(place: .forest, number: 2)

    private static let cache = LandCache()

    /// 記著最後一張：每次重算都要地圖，種子一樣就不重做。
    static func map(_ seed: UInt32) -> LandMap {
        cache.map(seed)
    }

    /// 這格在霧裡看得到什麼動靜。沒有動靜的是 nil。
    static func sign(_ kind: LandKind) -> LandSign? {
        switch kind {
        case .base: .smoke
        case let .find(find): fixed[find]
        case .home, .track, .sight: nil
        }
    }

    /// 不合格就換下一個子種子。一萬個種子都是第一次就合格；真的全部不合格時只剩家那一格，不當掉。
    static func make(_ seed: UInt32) -> LandMap {
        for turn in 0 ..< LandRule.turns {
            var draft = LandDraft(seed: seed &* 131 &+ UInt32(turn))
            if let tiles = draft.tiles() {
                return LandMap(seed: seed, tiles: tiles)
            }
        }
        return LandMap(seed: seed, tiles: [.home: LandDraft.home])
    }
}

/// 畫面、出發、背景合併都會來拿，所以上鎖。
private final class LandCache: @unchecked Sendable {
    private let lock = NSLock()
    private var last: LandMap?

    func map(_ seed: UInt32) -> LandMap {
        lock.lock()
        defer { lock.unlock() }
        if let last, last.seed == seed {
            return last
        }
        let made = LandMaker.make(seed)
        last = made
        return made
    }
}

/// 試做一張。距離都放大十倍算，才不用小數。
private struct LandDraft {
    /// 一塊地形的中心
    struct Hub {
        var bio: LandBio
        var x: Int
        var y: Int

        func far(_ spot: LandSpot) -> Int {
            let east = spot.x * 10 - x
            let south = spot.y * 10 - y
            return east * east + south * south
        }
    }

    struct Pick {
        var score: Int
        var spot: LandSpot
    }

    static let home = LandTile(bio: .meadow, kind: .home, roll: 0)
    /// 由北到南、由西到東的每一格
    static let spots: [LandSpot] = {
        let range = -LandRule.reach ... LandRule.reach
        return range.flatMap { south in range.map { LandSpot(x: $0, y: south) } }
    }()

    /// 圓周上四分之一圈的六個點；轉四次就是一整圈 24 個
    private static let rim = [(33, 0), (32, 9), (29, 17), (23, 23), (17, 29), (9, 32)]
    /// 三種地形照這個順序放，每種照陣列的順序
    private static let order: [(bio: LandBio, finds: [TripFind])] = [
        (.river, [2, 5, 6].map { TripFind(place: .river, number: $0) }),
        (.forest, [3, 6, 7].map { TripFind(place: .forest, number: $0) }),
        (.mountain, [1, 6, 8].map { TripFind(place: .mountain, number: $0) }),
    ]
    private static let bioMin = 12
    private static let baseCount = 4
    private static let baseGap = 5
    private static let baseFromHome = 3
    private static let findGap = 2

    private var dice: LandDice
    private var made: [LandSpot: LandTile] = [:]
    /// 已經放了發現的格子
    private var taken: [LandSpot] = []

    init(seed: UInt32) {
        dice = LandDice(seed: seed)
    }

    /// 不合格回 nil。
    mutating func tiles() -> [LandSpot: LandTile]? {
        let hubs = rollHubs()
        layGround(hubs)
        let isRoomy = LandDraft.order.allSatisfy { line in
            made.values.filter { $0.bio == line.bio }.count >= LandDraft.bioMin
        }
        guard isRoomy else { return nil }
        made[.home] = LandDraft.home
        putTraveler(hubs)
        guard putFinds(), putBases() else { return nil }
        putTracks()
        return made
    }

    // MARK: 地形

    private mutating func rollHubs() -> [Hub] {
        let isForestFirst = dice.roll(2) == 1
        let names: [LandBio] = isForestFirst
            ? [.river, .forest, .mountain]
            : [.river, .mountain, .forest]
        let spin = dice.roll(24)
        var hubs: [Hub] = []
        for (index, bio) in names.enumerated() {
            let turn = (spin + index * 8 + dice.roll(3) + 23) % 24
            let point = LandDraft.spoke(turn)
            hubs.append(Hub(bio: bio, x: point.x, y: point.y))
        }
        return hubs
    }

    private static func spoke(_ turn: Int) -> (x: Int, y: Int) {
        var (x, y) = rim[turn % rim.count]
        for _ in 0 ..< turn / rim.count {
            (x, y) = (-y, x)
        }
        return (x, y)
    }

    /// 最近的那塊地形；都太遠就是草地。加一點亂數，邊界才不是直的
    private mutating func layGround(_ hubs: [Hub]) {
        for spot in LandDraft.spots {
            var best = 1150
            var bio = LandBio.meadow
            for hub in hubs {
                let far = hub.far(spot) + dice.roll(500)
                if far < best {
                    best = far
                    bio = hub.bio
                }
            }
            made[spot] = LandTile(bio: bio, kind: .sight, roll: dice.roll(1000))
        }
    }

    // MARK: 上面的東西

    private mutating func putTraveler(_ hubs: [Hub]) {
        guard let forest = hubs.first(where: { $0.bio == .forest }) else { return }
        let sides = LandSpot.home.around.map { Pick(score: forest.far($0), spot: $0) }
        guard let spot = LandDraft.first(sides) else { return }
        made[spot]?.bio = .forest
        made[spot]?.kind = .find(LandMaker.traveler)
        taken = [spot]
    }

    private mutating func putFinds() -> Bool {
        for line in LandDraft.order {
            for find in line.finds {
                let pool = free(fromHome: LandDraft.findGap).filter { spot in
                    made[spot]?.bio == line.bio
                        && taken.allSatisfy { $0.gap(spot) >= LandDraft.findGap }
                }
                let picks = roll(pool) { $0.gap(.home) * 35 + $1.roll(600) }
                guard let spot = LandDraft.first(picks) else { return false }
                taken.append(spot)
                made[spot]?.kind = .find(find)
            }
        }
        return true
    }

    private mutating func putBases() -> Bool {
        let picks = roll(free(fromHome: LandDraft.baseFromHome)) { $1.roll(100_000) }
        var bases: [LandSpot] = []
        for pick in picks.sorted(by: LandDraft.isBefore) where bases.count < LandDraft.baseCount {
            let isApart = bases.allSatisfy { $0.gap(pick.spot) >= LandDraft.baseGap }
            if isApart {
                bases.append(pick.spot)
            }
        }
        for spot in bases {
            made[spot]?.kind = .base
        }
        return bases.count == LandDraft.baseCount
    }

    /// 剩下的四成是腳印
    private mutating func putTracks() {
        for spot in LandDraft.spots where made[spot]?.kind == .sight {
            let isTrack = dice.roll(10) < 4
            if isTrack {
                made[spot]?.kind = .track
            }
        }
    }

    /// 還沒放東西、離家夠遠的，照順序。
    private func free(fromHome gap: Int) -> [LandSpot] {
        LandDraft.spots.filter { made[$0]?.kind == .sight && $0.gap(.home) >= gap }
    }

    /// 照順序每格擲一次。
    private mutating func roll(
        _ pool: [LandSpot],
        score: (LandSpot, inout LandDice) -> Int
    ) -> [Pick] {
        var picks: [Pick] = []
        for spot in pool {
            picks.append(Pick(score: score(spot, &dice), spot: spot))
        }
        return picks
    }

    private static func first(_ picks: [Pick]) -> LandSpot? {
        picks.min(by: isBefore)?.spot
    }

    private static func isBefore(_ one: Pick, _ two: Pick) -> Bool {
        one.score == two.score ? one.spot.isBefore(two.spot) : one.score < two.score
    }
}
