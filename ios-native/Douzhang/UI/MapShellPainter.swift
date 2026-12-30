import CoreGraphics

private typealias Look = Tokens.MapShell
private typealias Shell = MapShell

/// 地圖空殼的圖：地面一張、每一排的樹與房子各一張、每種人一張。拖的時候一張都不重畫。
struct MapShellPainter {
    let isDark: Bool
    private let plain: [Character: UInt32]

    init(isDark: Bool) {
        self.isDark = isDark
        plain = Tokens.TribeArt.palette.mapValues { $0.rgb(dark: isDark).argb }
    }

    // MARK: 地面

    func ground(_ land: MapShellLand) -> CGImage? {
        var plate = MapPlate(wide: Shell.wide, tall: Shell.tall)
        for tile in land.tiles {
            soil(tile, on: &plate)
        }
        for tile in land.tiles where tile.owner != .nobody {
            edges(tile, of: land, on: &plate)
        }
        return plate.image()
    }

    private func soil(_ tile: MapTile, on plate: inout MapPlate) {
        let x = tile.col * Shell.tileWide
        let y = tile.row * Shell.tileTall
        plate.fill(x: x, y: y, cols: Shell.tileWide, rows: Shell.tileTall, tone(tile))
        if tile.ground == .water {
            plate.fill(x: x + 4 + tile.dice % 6, y: y + 6, cols: 7, rows: 1, ink(Look.wave))
        } else if tile.ground != .ford, tile.dice % 5 < 2 {
            let blade = tile.owner == .nobody ? Look.blade : Look.bladeOwned
            plate.fill(x: x + 3 + tile.dice % 9, y: y + 7, cols: 3, rows: 1, ink(blade))
        }
    }

    private func tone(_ tile: MapTile) -> UInt32 {
        switch tile.ground {
        case .water: return ink(Look.water)
        case .ford: return ink(Look.ford)
        default: break
        }
        switch tile.owner {
        case .nobody: return ink(Look.wild)
        case .mine: return ink(Look.mine)
        case .blue, .red:
            let team = team(tile.owner).bright.rgb(dark: isDark)
            return Look.wild.rgb(dark: isDark).mixed(with: team, by: Look.teamMix).argb
        }
    }

    /// 領土外圍的線：你的一個像素，別人的兩個，不只靠顏色分
    private func edges(_ tile: MapTile, of land: MapShellLand, on plate: inout MapPlate) {
        let isMine = tile.owner == .mine
        let tone = ink(isMine ? Look.edge : team(tile.owner).bright)
        let line = isMine ? 1 : 2
        let (wide, tall) = (Shell.tileWide, Shell.tileTall)
        let (x, y) = (tile.col * wide, tile.row * tall)
        func isOpen(_ right: Int, _ down: Int) -> Bool {
            land.beside(tile, right: right, down: down)?.owner != tile.owner
        }
        if isOpen(0, -1) {
            plate.fill(x: x, y: y, cols: wide, rows: line, tone)
        }
        if isOpen(0, 1) {
            plate.fill(x: x, y: y + tall - line, cols: wide, rows: line, tone)
        }
        if isOpen(-1, 0) {
            plate.fill(x: x, y: y, cols: line, rows: tall, tone)
        }
        if isOpen(1, 0) {
            plate.fill(x: x + wide - line, y: y, cols: line, rows: tall, tone)
        }
    }

    // MARK: 一排東西

    /// 第幾排的樹、石頭、房子。圖的底邊貼著那一排地的底邊
    func strip(_ row: Int, of land: MapShellLand) -> CGImage? {
        var plate = MapPlate(wide: Shell.wide, tall: Look.stripTall)
        let first = row * Shell.cols
        for tile in land.tiles[first ..< first + Shell.cols] {
            if let thing = tile.thing {
                place(thing, on: tile, plate: &plate)
            } else if tile.owner == .nobody {
                grow(tile, on: &plate)
            }
        }
        return plate.image()
    }

    private func grow(_ tile: MapTile, on plate: inout MapPlate) {
        let x = tile.col * Shell.tileWide
        let foot = Look.stripTall - 1
        func put(_ sprite: PixelSprite, _ right: Int, up lift: Int = 0) {
            plate.stamp(sprite, x: x + right, y: foot - lift - sprite.height, inks: plain)
        }
        let scenery = PixelArtScenery.self
        switch tile.ground {
        case .tree:
            put(tile.dice > 400 ? scenery.pine : scenery.tree, 0, up: 5)
            put(tile.dice % 200 > 100 ? scenery.pine : scenery.tree, 8)
        case .rock:
            put(scenery.rock, 2, up: 6)
            put(scenery.rock, 5)
        case .berry:
            put(PixelArtFindsRiver.berries, 3, up: 1)
        case .grass, .water, .ford:
            break
        }
    }

    private func place(_ thing: MapThing, on tile: MapTile, plate: inout MapPlate) {
        let sprite = sprite(thing)
        plate.stamp(
            sprite,
            x: tile.col * Shell.tileWide + (Shell.tileWide - sprite.width) / 2,
            y: Look.stripTall - 1 - sprite.height,
            inks: tile.owner == .mine ? plain : dyed(tile.owner)
        )
    }

    private func sprite(_ thing: MapThing) -> PixelSprite {
        switch thing {
        case let .house(god, tier): PixelArt.building(god, tier: tier)
        case let .small(god): PixelArt.thing(god, tier: 0)
        case .campfire: PixelArtScenery.campfire
        case .watchtower: PixelArtScenery.watchtower
        case .fountain: PixelArtScenery.fountain
        case .spire: PixelArtScenery.spire
        case .gatehouse: PixelArtScenery.gatehouse
        }
    }

    // MARK: 人

    /// 人的圖比人寬兩格、高四格：長矛畫在右邊
    static let folkWide = 10
    static let folkTall = 14

    func folk(_ walker: MapWalker, step isStep: Bool) -> CGImage? {
        var plate = MapPlate(wide: Self.folkWide, tall: Self.folkTall)
        let sprite = PixelArt.folk(walker.look, pose: .walk, step: isStep, looks: 4)
        let inks = walker.owner == .mine ? plain : dyed(walker.owner)
        plate.stamp(sprite, x: 0, y: Self.folkTall - sprite.height, inks: inks)
        if walker.hasSpear, let wood = plain["B"], let tip = plain["w"] {
            plate.fill(x: 8, y: 2, cols: 1, rows: 11, wood)
            plate.fill(x: 8, y: 0, cols: 1, rows: 2, tip)
        }
        return plate.image()
    }

    // MARK: 顏色

    private func ink(_ tint: TintPair) -> UInt32 {
        tint.rgb(dark: isDark).argb
    }

    private func team(_ owner: MapOwner) -> (bright: TintPair, deep: TintPair) {
        owner == .blue ? (Look.blue, Look.blueDeep) : (Look.red, Look.redDeep)
    }

    /// 衣服、布、旗這些字換成那個部落的顏色
    private func dyed(_ owner: MapOwner) -> [Character: UInt32] {
        let (bright, deep) = team(owner)
        var inks = plain
        for key in "byrTcml" {
            inks[key] = ink(bright)
        }
        for key in "BYRtM" {
            inks[key] = ink(deep)
        }
        return inks
    }
}
