/// 地圖空殼（12-31）：開放地圖動工前，先量拖動順不順用的一張假地圖。不存檔、不接部落。
/// 格子、家、河的位置照 OO 規格 1.1；樹石怎麼散是這裡自己排的，不是正式那張。
enum MapShell {
    static let cols = 30
    static let rows = 26
    /// 一塊地幾個像素寬、幾個像素高
    static let tileWide = 20
    static let tileTall = 17
    static let wide = cols * tileWide
    static let tall = rows * tileTall
    /// 家的 6×6，左上角那一塊
    static let homeCol = 11
    static let homeRow = 12
    static let homeSide = 6
    /// 能開的有幾塊；平常的量你有幾塊、最滿的量你有幾塊
    static let openable = 728
    static let usualMine = 236
    static let fullMine = 455

    /// 家的正中間（像素）
    static let homeSpot = MapSpot(
        x: (homeCol + homeSide / 2) * tileWide,
        y: (homeRow + homeSide / 2) * tileTall
    )

    /// 點在哪一塊（像素座標）；圖外面是 nil
    static func tile(x: Double, y: Double) -> Int? {
        guard x >= 0, y >= 0, x < Double(wide), y < Double(tall) else { return nil }
        return Int(y) / tileTall * cols + Int(x) / tileWide
    }
}

struct MapSpot: Equatable {
    var x: Int
    var y: Int
}

enum MapGround {
    case tree, grass, rock, berry, water, ford

    /// 河與淺灘不能開
    var canOpen: Bool {
        self != .water && self != .ford
    }
}

enum MapOwner {
    case nobody, mine, blue, red
}

/// 地上的東西
enum MapThing: Equatable {
    case house(TribeGod, Int)
    case small(TribeGod)
    case campfire, watchtower, fountain, spire, gatehouse
}

struct MapTile: Equatable {
    let col: Int
    let row: Int
    let ground: MapGround
    /// 0–999，固定的亂數：同一塊每次都長一樣
    let dice: Int
    var owner = MapOwner.nobody
    var thing: MapThing?
}

/// 擺多少東西：平常三十樣剛蓋好的樣子，或規格說的最壞的量
enum MapLoad: String, CaseIterable {
    case usual, full
}

struct MapShellLand: Equatable {
    private(set) var tiles: [MapTile]

    init(_ load: MapLoad) {
        tiles = (0 ..< MapShell.cols * MapShell.rows).map(Self.wild)
        share(load)
        settle(load)
    }

    func count(_ owner: MapOwner) -> Int {
        tiles.count { $0.owner == owner }
    }

    /// 旁邊那一塊；圖外面是 nil
    func beside(_ tile: MapTile, right: Int, down: Int) -> MapTile? {
        let col = tile.col + right
        let row = tile.row + down
        guard (0 ..< MapShell.cols).contains(col), (0 ..< MapShell.rows).contains(row) else {
            return nil
        }
        return tiles[row * MapShell.cols + col]
    }

    /// 開一塊沒人的地。空殼點了就開，不用走一趟。有開回 true
    mutating func open(_ index: Int) -> Bool {
        guard tiles.indices.contains(index), tiles[index].owner == .nobody,
              tiles[index].ground.canOpen else { return false }
        tiles[index].owner = .mine
        return true
    }

    // MARK: 排地圖

    private static func wild(_ index: Int) -> MapTile {
        let col = index % MapShell.cols
        let row = index / MapShell.cols
        let dice = roll(col, row)
        let ground: MapGround
        if col == 4 || col == 5 {
            ground = row == 8 || row == 19 ? .ford : .water
        } else {
            switch dice {
            case ..<800: ground = .tree
            case ..<880: ground = .grass
            case ..<950: ground = .rock
            default: ground = .berry
            }
        }
        return MapTile(col: col, row: row, ground: ground, dice: dice)
    }

    /// 同一格永遠同一個數字，不用存
    private static func roll(_ col: Int, _ row: Int) -> Int {
        var mixed = UInt32(truncatingIfNeeded: col &* 374_761 &+ row &* 668_265 &+ 1231)
        mixed = (mixed ^ (mixed >> 13)) &* 1_274_126_177
        mixed ^= mixed >> 16
        return Int(mixed % 1000)
    }

    /// 誰有哪些地：最滿的量先把離兩個營地近的分給他們，剩下的都是你的
    private mutating func share(_ load: MapLoad) {
        let open = tiles.indices.filter { tiles[$0].ground.canOpen }
        let theirs = load == .full ? MapShell.openable - MapShell.fullMine : 40
        let nearCamps = open.sorted { rank($0, campReach) < rank($1, campReach) }
        for index in nearCamps.prefix(theirs) {
            let tile = tiles[index]
            let blue = reach(tile, MapCamp.blue.tile)
            tiles[index].owner = blue <= reach(tile, MapCamp.red.tile) ? .blue : .red
        }
        let mine = load == .full ? MapShell.fullMine : MapShell.usualMine
        let left = open.filter { tiles[$0].owner == .nobody }
        for index in left.sorted(by: { rank($0, homeReach) < rank($1, homeReach) }).prefix(mine) {
            tiles[index].owner = .mine
        }
    }

    /// 近的在前，一樣近照亂數，再一樣照編號
    private func rank(_ index: Int, _ far: (MapTile) -> Int) -> Int {
        (far(tiles[index]) * 1000 + tiles[index].dice) * tiles.count + index
    }

    private func campReach(_ tile: MapTile) -> Int {
        min(reach(tile, MapCamp.blue.tile), reach(tile, MapCamp.red.tile))
    }

    private func reach(_ tile: MapTile, _ spot: MapSpot) -> Int {
        max(abs(tile.col - spot.x), abs(tile.row - spot.y))
    }

    private func homeReach(_ tile: MapTile) -> Int {
        let last = MapShell.homeSide - 1
        let side = max(MapShell.homeCol - tile.col, tile.col - MapShell.homeCol - last)
        let deep = max(MapShell.homeRow - tile.row, tile.row - MapShell.homeRow - last)
        return max(side, deep, 0)
    }

    // MARK: 放東西

    /// 三十樣排在家裡，正中間空一塊給營火；最滿的量再加打下來的四棟與兩樣小東西
    private mutating func settle(_ load: MapLoad) {
        let gods: [TribeGod] = [.earth, .forge, .wisdom, .stars, .strength, .nameless]
        var things = (1 ... 5).flatMap { tier in gods.map { MapThing.house($0, tier) } }
        things.insert(.campfire, at: 15)
        things += [.small(.stars), .small(.earth), .small(.wisdom)]
        for (slot, thing) in things.enumerated() {
            let col = MapShell.homeCol + slot % MapShell.homeSide
            let row = MapShell.homeRow + slot / MapShell.homeSide
            tiles[row * MapShell.cols + col].thing = thing
        }
        put(.watchtower, col: 9, row: 13)
        if load == .full {
            put(.fountain, col: 9, row: 15)
            put(.spire, col: 18, row: 14)
            put(.gatehouse, col: 18, row: 16)
            put(.small(.nameless), col: 13, row: 10)
            put(.small(.forge), col: 15, row: 10)
        }
        for camp in MapCamp.allCases {
            put(.campfire, col: camp.tile.x, row: camp.tile.y)
            put(.small(.strength), col: camp.tile.x - 1, row: camp.tile.y - 1)
            put(.small(.strength), col: camp.tile.x + 1, row: camp.tile.y - 1)
        }
    }

    private mutating func put(_ thing: MapThing, col: Int, row: Int) {
        tiles[row * MapShell.cols + col].thing = thing
    }
}

/// 兩個營地在哪
enum MapCamp: CaseIterable {
    case blue, red

    var tile: MapSpot {
        self == .blue ? MapSpot(x: 25, y: 4) : MapSpot(x: 26, y: 21)
    }
}
