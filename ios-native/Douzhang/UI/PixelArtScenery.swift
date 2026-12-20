/// 一樣場景小物擺在寬的幾成（0 貼左、1 貼右）。
struct PixelProp: Equatable {
    let sprite: PixelSprite
    let share: Double
}

/// 一個時代的佈景：地平線上鋪滿的那一條、遠處的樹與石頭、天上的雲、最前面的村民、右下角那樣東西。
struct PixelDecor: Equatable {
    var tile: PixelSprite?
    var far: [PixelProp]
    var clouds: [Double]
    var villagers: [PixelSprite]
    var corner: PixelSprite
    /// 右下角會動的話，另一拍換這張（營火）
    var cornerAlt: PixelSprite?
}

/// 場景小物：樹、石頭、營火、柵欄、石牆、旗子、太陽、雲。
enum PixelArtScenery {
    static let tree = PixelSprite([
        "...llllll...",
        "..llllllll..",
        ".llLlllllll.",
        "llllllLlllll",
        "lLllllllllLl",
        "llllLlllllll",
        ".llllllLlll.",
        "..LLLLLLLL..",
        ".....BB.....",
        ".....BB.....",
        "....BBBB....",
    ])

    /// 石器時代的枯樹
    static let bareTree = PixelSprite([
        "..B....B..",
        "..B...B...",
        "B..B..B..B",
        ".B.BB.B.B.",
        "..B.BBB...",
        "...BBB....",
        "....BB....",
        "....BB....",
        "....BB....",
        "...BBBB...",
    ])

    static let rock = PixelSprite([
        "...ggg....",
        "..gggggG..",
        ".ggggggGG.",
        "gggggggGGG",
        "ggggggGGGG",
        "GGGGGGGGGG",
    ])

    /// 營火，兩拍輪流
    static let campfire = PixelSprite([
        "....f.....",
        "....ff....",
        "...fof....",
        "...oofo...",
        "..oorofo..",
        "..orrroo..",
        ".BorrrroB.",
        "BBBrrrBBBB",
        ".BBBBBBBB.",
    ])

    static let campfireAlt = PixelSprite([
        ".....f....",
        "....ff....",
        "....fof...",
        "...ofoo...",
        "..oforoo..",
        "..oorrro..",
        ".BorrrroB.",
        "BBBrrrBBBB",
        ".BBBBBBBB.",
    ])

    /// 農耕時代的柵欄，沿著地平線一段接一段
    static let fence = PixelSprite([
        "b...b...",
        "b...b...",
        "bbbbbbbb",
        "b...b...",
        "bbbbbbbb",
        "B...B...",
    ])

    /// 農耕時代右下角的一小塊麥田
    static let wheat = PixelSprite([
        "y.y.y.y.y.y.y.y.",
        "yYyYyYyYyYyYyYyY",
        "YlYlYlYlYlYlYlYl",
        "lLlLlLlLlLlLlLlL",
        "BBBBBBBBBBBBBBBB",
    ])

    /// 青銅時代的石牆，沿著地平線一段接一段
    static let wall = PixelSprite([
        "gg..gg..",
        "gg..gg..",
        "gggggggg",
        "gggGgggG",
        "gGgggGgg",
        "gggGgggG",
        "GGGGGGGG",
    ])

    /// 牆上的小旗
    static let flag = PixelSprite([
        "k.....",
        "krrrrr",
        "krrrr.",
        "krrrrr",
        "k.....",
        "k.....",
        "k.....",
        "k.....",
        "k.....",
        "k.....",
    ])

    /// 青銅時代右下角的大旗：青銅的徽、石頭底座
    static let standard = PixelSprite([
        "m.......",
        "krrrrrr.",
        "krmmrrrr",
        "krmmrrr.",
        "krrrrrrr",
        "krrrrr..",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "GGG.....",
        "GGGG....",
    ])

    static let sun = PixelSprite([
        "..ffff..",
        ".ffffff.",
        "ffffffff",
        "ffffffff",
        "ffffffff",
        "ffffffff",
        ".ffffff.",
        "..ffff..",
    ])

    static let cloud = PixelSprite([
        "....wwww......",
        "..wwwwwwww.ww.",
        ".wwwwwwwwwwwww",
        "wwwwwwwwwwwwww",
        ".wwwwwwwwwwww.",
    ])

    static let all = [
        tree, bareTree, rock, campfire, campfireAlt, fence, wheat, wall, flag, standard, sun, cloud,
    ]
}

/// 三個時代各擺什麼。
extension PixelArtScenery {
    /// 石器：荒地、枯樹、石頭，右下角一堆營火
    static let stone = PixelDecor(
        tile: nil,
        far: [
            PixelProp(sprite: rock, share: 0.06),
            PixelProp(sprite: bareTree, share: 0.3),
            PixelProp(sprite: rock, share: 0.62),
            PixelProp(sprite: bareTree, share: 0.9),
        ],
        clouds: [],
        villagers: [PixelArtSpirits.villager],
        corner: campfire,
        cornerAlt: campfireAlt
    )

    /// 農耕：柵欄、樹，右下角一塊麥田
    static let farming = PixelDecor(
        tile: fence,
        far: [
            PixelProp(sprite: tree, share: 0.1),
            PixelProp(sprite: tree, share: 0.48),
            PixelProp(sprite: tree, share: 0.92),
        ],
        clouds: [0.12, 0.55],
        villagers: [PixelArtSpirits.villager, PixelArtSpirits.farmer],
        corner: wheat,
        cornerAlt: nil
    )

    /// 青銅：石牆、牆上的旗，右下角一面大旗
    static let bronze = PixelDecor(
        tile: wall,
        far: [
            PixelProp(sprite: flag, share: 0.08),
            PixelProp(sprite: tree, share: 0.36),
            PixelProp(sprite: flag, share: 0.66),
            PixelProp(sprite: flag, share: 0.94),
        ],
        clouds: [0.1, 0.5],
        villagers: [PixelArtSpirits.villager, PixelArtSpirits.farmer],
        corner: standard,
        cornerAlt: nil
    )

    static let decors: [TribeEra: PixelDecor] = [
        .stone: stone,
        .farming: farming,
        .bronze: bronze,
    ]

    static func decor(_ era: TribeEra) -> PixelDecor {
        decors[era] ?? stone
    }
}
