/// 地圖要畫的全部。畫面從 TripSnapshot 做出來；一格一格看的時候再填 veil。
struct LandScene: Equatable, Sendable {
    var map: LandMap
    var open: [LandSpot: LandStop]
    var signs: [LandSpot: LandSign]
    var target: LandSpot?
    /// 往目標走的第一格：虛線從這裡開始
    var next: LandSpot?
    var people: Int
    /// 家與走到的平地各改到第幾級：0 帳篷、1 草屋、2 石頭屋
    var camps: [LandSpot: Int]
    /// 亮著的格子：客人說那裡有東西
    var lit: Set<LandSpot>
    /// 動靜旁邊畫小「＋」的：手上有東西配得上
    var fits: Set<LandSpot>
    /// 還沒給看的格子 → 霧散了幾成，0 是還蓋著
    var veil: [LandSpot: Double] = [:]
    /// 插在家的旗（第 12 題選的）；還沒選是 nil
    var flag: TripKeep?

    init(_ shot: TripSnapshot) {
        map = shot.map
        open = shot.open
        signs = shot.signs
        target = shot.target
        next = shot.next
        people = shot.people
        camps = shot.camps
        lit = Set(shot.news.keys)
        fits = Set(shot.matches.compactMap { spot, match in
            if case .with = match {
                return spot
            }
            return nil
        })
        let flags: [TripKeep] = [.riverFlag, .mountainFlag]
        flag = flags.first { shot.items.contains(.keep($0)) }
    }

    /// 還有格子完全蓋著：這時不畫目標，看完再說
    var hasShut: Bool {
        veil.values.contains { $0 <= 0 }
    }

    /// 這格現在看得到地面（含霧正在散的）
    func isShown(_ spot: LandSpot) -> Bool {
        if spot == .home {
            return true
        }
        guard open[spot] != nil else { return false }
        return (veil[spot] ?? 1) > 0
    }

    /// 還蓋著、而且隔壁走過
    func isEdge(_ spot: LandSpot) -> Bool {
        !isShown(spot) && spot.around.contains { isShown($0) }
    }

    /// 這格的地面與霧長什麼樣。不在地圖上的（還沒做的地區）是雲
    func look(_ spot: LandSpot) -> LandLook {
        guard let tile = map.tiles[spot] else { return .cloud }
        guard isShown(spot) else { return .fog(tile.bio, edge: isEdge(spot)) }
        let around = spot.around
        return .open(LandYard(
            bio: tile.bio,
            thing: thing(spot),
            way: open[spot]?.way,
            streams: around.map { map.tiles[$0]?.bio == .river && isShown($0) },
            mists: around.map { map.tiles[$0] != nil && !isShown($0) }
        ))
    }

    private func thing(_ spot: LandSpot) -> LandThing {
        if spot == .home {
            return .home(flag, level: camps[.home] ?? 0)
        }
        guard let stop = open[spot] else { return .bare }
        if stop.isBase {
            return .base(level: camps[spot] ?? 0)
        }
        if let find = stop.find {
            return .find(find)
        }
        // 腳印那格指得出方向才空著給腳印，不然跟風景一樣長樹、開花
        return stop.way == nil ? .sight : .bare
    }
}

/// 一格走過的地面。
struct LandYard: Equatable, Sendable {
    var bio: LandBio
    var thing: LandThing
    /// 腳印往哪邊；沒有腳印是 nil
    var way: LandWay?
    /// 上、右、下、左：隔壁是不是也走過的河、是不是還有霧
    var streams: [Bool]
    var mists: [Bool]

    /// 上面沒站東西的河：水光在會動的那一層畫
    var isRippling: Bool {
        bio == .river && way == nil && (thing == .sight || thing == .bare)
    }
}

/// 站在一格上的東西。
enum LandThing: Equatable, Sendable {
    /// 空著：腳印那格
    case bare
    /// 風景：樹、山、花
    case sight
    case home(TripKeep?, level: Int)
    case base(level: Int)
    case find(TripFind)
}

enum LandLook: Equatable, Sendable {
    case cloud
    case fog(LandBio, edge: Bool)
    case open(LandYard)
}

/// 從哪一格開始、幾格寬、幾格高。
struct LandWindow: Equatable, Sendable {
    var top: LandSpot
    var columns: Int
    var rows: Int

    init(top: LandSpot, columns: Int, rows: Int) {
        self.top = top
        self.columns = min(max(0, columns), Tokens.Land.mostCells)
        self.rows = min(max(0, rows), Tokens.Land.mostCells)
    }

    /// 由左到右、由上到下
    var spots: [LandSpot] {
        (0 ..< rows).flatMap { row in
            (0 ..< columns).map { LandSpot(x: top.x + $0, y: top.y + row) }
        }
    }

    /// 這格的左上角在畫紙的第幾個像素
    func origin(_ spot: LandSpot) -> LandSpot {
        let side = Tokens.Land.side
        return LandSpot(x: (spot.x - top.x) * side, y: (spot.y - top.y) * side)
    }

    /// 透明的一張畫紙，大小剛好
    var paper: LandPaper {
        LandPaper(wide: columns * Tokens.Land.side, tall: rows * Tokens.Land.side)
    }
}

/// 不會動的那一層要的全部。內容一樣就是同一張圖，拿來當快取的鑰匙。
struct LandPlate: Equatable, Sendable {
    var seed: UInt32
    var window: LandWindow
    var looks: [LandLook]

    init(_ scene: LandScene, window: LandWindow) {
        seed = scene.map.seed
        self.window = window
        looks = window.spots.map { scene.look($0) }
    }
}
