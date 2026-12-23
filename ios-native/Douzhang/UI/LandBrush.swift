private typealias Land = Tokens.Land

/// 亂數的種類：同一格的小點、霧、花各抽各的。數字跟原型一樣。
enum LandSalt {
    static let speckX = 0
    static let speckY = 20
    static let tree = 40
    static let peak = 41
    static let flowerX = 50
    static let flowerY = 60
    static let puffX = 70
    static let puffY = 80
    static let curl = 90
    static let glowX = 100
    static let glowY = 110
    static let veil = 200
}

/// 畫地圖的筆：地面與站在上面的東西；霧在 LandBrushFog.swift。畫法照原型 src.html。
struct LandBrush {
    var paper: LandPaper
    let inks: LandInks
    let noise: LandNoise

    /// 這格在亂數裡的編號：第一區跟原型一樣從左上角數，外面的雲另外數
    static func index(_ spot: LandSpot) -> Int {
        let reach = LandRule.reach
        let side = reach * 2 + 1
        let east = spot.x + reach
        let south = spot.y + reach
        if (0 ..< side).contains(east), (0 ..< side).contains(south) {
            return south * side + east
        }
        return (south + 9) * 40 + east
    }

    // MARK: 基本的筆

    /// origin 是那一格的左上角
    mutating func fill(_ dye: LandDye, _ box: LandBox, at origin: LandSpot) {
        let moved = LandBox(origin.x + box.x, origin.y + box.y, box.wide, box.tall)
        paper.fill(inks[dye], moved)
    }

    /// 左右的中間與腳對在 origin 加 spot。flat 有值就整張塗同一個顏色
    mutating func stamp(
        _ sprite: PixelSprite,
        _ spot: LandSpot,
        at origin: LandSpot,
        flat: LandDye? = nil
    ) {
        let left = origin.x + spot.x - sprite.width / 2
        let top = origin.y + spot.y - sprite.height
        for run in sprite.runs {
            guard let ink = inks.ink(run.key) else { continue }
            let tone = flat.map { inks[$0] } ?? ink
            paper.fill(tone, LandBox(left + run.col, top + run.row, run.length, 1))
        }
    }

    /// 一朵小十字：花、光點
    mutating func cross(_ dye: LandDye, center: LandDye, x: Int, y: Int, at origin: LandSpot) {
        fill(dye, LandBox(x - 1, y, 3, 1), at: origin)
        fill(dye, LandBox(x, y - 1, 1, 3), at: origin)
        fill(center, LandBox(x, y, 1, 1), at: origin)
    }

    // MARK: 一格

    mutating func tile(_ look: LandLook, spot: LandSpot, at origin: LandSpot) {
        let index = LandBrush.index(spot)
        switch look {
        case .cloud:
            cloud(index, at: origin)
        case let .fog(bio, edge):
            fog(index, bio: bio, edge: edge, at: origin)
        case let .open(yard):
            ground(index, yard, at: origin)
            curl(index, yard, at: origin)
        }
    }

    private mutating func ground(_ index: Int, _ yard: LandYard, at origin: LandSpot) {
        let dyes = LandBrush.dyes(yard.bio)
        fill(dyes.base, LandBox(0, 0, Land.side, Land.side), at: origin)
        for count in 0 ..< Land.speckCount {
            let x = noise.roll(index, LandSalt.speckX + count, Land.speckRoom)
            let y = noise.roll(index, LandSalt.speckY + count, Land.speckRoom)
            fill(dyes.speck, LandBox(x, y, Land.speck.wide, Land.speck.tall), at: origin)
        }
        if yard.bio == .river {
            stream(.bank, inset: Land.bankInset, sides: yard.streams, at: origin)
            stream(.water, inset: Land.waterInset, sides: yard.streams, at: origin)
            if !yard.isRippling {
                shine(frame: 0, at: origin)
            }
        }
        if let way = yard.way {
            prints(way, at: origin)
        }
        if yard.thing == .sight {
            scenery(index, yard.bio, at: origin)
        }
    }

    /// 走到的東西：畫在所有地面的後面，才不會被下面那格蓋掉
    mutating func thing(_ thing: LandThing, at origin: LandSpot) {
        switch thing {
        case .bare, .sight:
            break
        case let .home(flag, level):
            if let flag {
                stamp(PixelArt.keep(flag), Land.homeFlag, at: origin)
            }
            stamp(PixelArt.camp(level: level), Land.homeTent, at: origin)
        case let .base(level):
            stamp(PixelArt.camp(level: level), Land.thingSpot, at: origin)
        case let .find(find):
            stamp(PixelArt.find(find), Land.thingSpot, at: origin)
        }
    }

    private static func dyes(_ bio: LandBio) -> (base: LandDye, speck: LandDye) {
        switch bio {
        case .meadow, .river: (.meadow, .meadowSpeck)
        case .forest: (.forest, .forestSpeck)
        case .mountain: (.mountain, .mountainSpeck)
        }
    }

    /// 一灘水，往也是河的那幾邊接過去。sides 是上、右、下、左
    private mutating func stream(
        _ dye: LandDye,
        inset: Int,
        sides: [Bool],
        at origin: LandSpot
    ) {
        let side = Land.side
        let long = side - inset * 2
        let short = long - 2
        let reach = inset + 1
        let far = side - reach
        fill(dye, LandBox(inset, reach, long, short), at: origin)
        fill(dye, LandBox(reach, inset, short, long), at: origin)
        let arms = [
            LandBox(reach, 0, short, reach),
            LandBox(far, reach, reach, short),
            LandBox(reach, far, short, reach),
            LandBox(0, reach, reach, short),
        ]
        for (arm, isOn) in zip(arms, sides) where isOn {
            fill(dye, arm, at: origin)
        }
    }

    /// 水面的兩道反光，一左一右慢慢錯開
    mutating func shine(frame: Int, at origin: LandSpot) {
        let sway = frame / Land.slow % Land.slow
        for (order, shine) in Land.shines.enumerated() {
            var moved = shine
            moved.x += order == 0 ? sway : -sway
            fill(.shine, moved, at: origin)
        }
    }

    /// 四個腳印朝那個方向走，左右腳錯開
    private mutating func prints(_ way: LandWay, at origin: LandSpot) {
        let isFlat = way.east != 0 && way.south == 0
        for count in 0 ..< Land.printCount {
            // 兩倍算，才不會有半個像素；最後加一再除二等於四捨五入
            let ahead = (count * 2 - Land.printCount + 1) * Land.printStep
            let sway = (count % 2 == 0 ? -Land.printSway : Land.printSway) * 2
            let middle = Land.side - Land.printWide
            let x = (middle + way.east * ahead - way.south * sway + 1) / 2
            let y = (middle + way.south * ahead + way.east * sway + 1) / 2
            let long = isFlat ? Land.printWide : Land.printLong
            fill(.track, LandBox(x, y, Land.printWide, long), at: origin)
        }
    }

    /// 什麼都沒有的格子：樹、山、石頭、小白花
    private mutating func scenery(_ index: Int, _ bio: LandBio, at origin: LandSpot) {
        switch bio {
        case .forest:
            let isPine = noise.share(index, LandSalt.tree) < Land.pineShare
            stamp(PixelArtScenery.pine, Land.backTree, at: origin)
            let front = isPine ? PixelArtScenery.pine : PixelArtScenery.tree
            stamp(front, Land.frontTree, at: origin)
        case .mountain:
            if noise.share(index, LandSalt.peak) < Land.peakShare {
                stamp(PixelArtPlaces.mountain, Land.peak, at: origin)
            } else {
                stamp(PixelArtScenery.rock, Land.rock, at: origin)
            }
        case .meadow:
            for count in 0 ..< Land.flowerCount {
                let x = noise.roll(index, LandSalt.flowerX + count, Land.flowers.wide)
                let y = noise.roll(index, LandSalt.flowerY + count, Land.flowers.tall)
                let spot = LandSpot(x: Land.flowers.x + x, y: Land.flowers.y + y)
                cross(.petal, center: .gold, x: spot.x, y: spot.y, at: origin)
            }
        case .river:
            break
        }
    }
}
