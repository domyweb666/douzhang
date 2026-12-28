/// 開包的像素圖（KK）：四個等級的字母照原型抄；包與稀有的東西用以前地圖留下來的圖，不另外畫。
enum PixelArtSack {
    /// 村民扛回來的那一包
    static let bag = PixelArtKeeps.basket

    static func letter(_ grade: SackGrade) -> PixelSprite {
        switch grade {
        case .c: letterC
        case .b: letterB
        case .a: letterA
        case .s: letterS
        }
    }

    static let letterC = PixelSprite([
        ".kkkk",
        "k....",
        "k....",
        "k....",
        "k....",
        "k....",
        ".kkkk",
    ])

    static let letterB = PixelSprite([
        "kkkk.",
        "k...k",
        "k...k",
        "kkkk.",
        "k...k",
        "k...k",
        "kkkk.",
    ])

    static let letterA = PixelSprite([
        ".kkk.",
        "k...k",
        "k...k",
        "kkkkk",
        "k...k",
        "k...k",
        "k...k",
    ])

    static let letterS = PixelSprite([
        ".kkkk",
        "k....",
        "k....",
        ".kkk.",
        "....k",
        "....k",
        "kkkk.",
    ])

    static func rare(_ rare: SackRare) -> PixelSprite {
        rares[rare] ?? bag
    }

    /// 二十四樣都有（測試查過）
    static let rares: [SackRare: PixelSprite] = [
        .berries: PixelArtFindsRiver.berries,
        .dog: PixelArtFindsForest.dog,
        .blueStone: PixelArtFindsMountain.blueStone,
        .flute: PixelArtFindsRiver.flute,
        .honey: PixelArtFindsForest.honey,
        .plume: PixelArtFindsMountain.plume,
        .glowfish: PixelArtFindsRiver.glowfish,
        .fawn: PixelArtFindsForest.fawn,
        .iceFlower: PixelArtFindsMountain.iceFlower,
        .blade: PixelArtKeeps.blade,
        .water: PixelArtFindsRiver.water,
        .nest: PixelArtFindsForest.nest,
        .roundStone: PixelArtFindsMountain.roundStone,
        .jar: PixelArtKeeps.jar,
        .frog: PixelArtFindsRiver.frog,
        .snow: PixelArtFindsMountain.snow,
        .feather: PixelArtKeeps.feather,
        .crab: PixelArtFindsRiver.crab,
        .handprint: PixelArtFindsMountain.handprint,
        .cane: PixelArtKeeps.cane,
        .catfish: PixelArtFindsRiver.catfish,
        .hotSpring: PixelArtFindsMountain.hotSpring,
        .riverFlag: PixelArtKeeps.riverFlag,
        .mountainFlag: PixelArtKeeps.mountainFlag,
    ]
}
