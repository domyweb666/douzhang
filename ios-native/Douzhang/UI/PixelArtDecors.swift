extension PixelDecor {
    /// 最高的那樣比地平線高幾格（腳往地面裡踩 horizonSink 格）
    var rise: Int {
        let tallest = far.map(\.sprite.height).max() ?? 0
        return max(0, max(tallest, tile?.height ?? 0) - Tokens.TribeArt.horizonSink)
    }

    /// far 裡第幾個是樹：偶爾晃一下樹梢的
    var trees: [Int] {
        far.indices.filter { PixelArtScenery.swaying.contains(far[$0].sprite) }
    }
}

/// 五個時代各擺什麼。far 照順序畫，後面的蓋在前面的上面。
extension PixelArtScenery {
    /// 全部的場景小物（測試逐張查）
    static let all = basics + ironThings + cityThings

    /// 樹梢會晃的
    static let swaying = [tree, bareTree, pine, cypress]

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

    /// 鐵器：木柵後面兩座遠山，松樹與瞭望塔，右下角鐵砧
    static let iron = PixelDecor(
        tile: palisade,
        far: [
            PixelProp(sprite: mountain, share: 0.3),
            PixelProp(sprite: pine, share: 0.05),
            PixelProp(sprite: pine, share: 0.5),
            PixelProp(sprite: watchtower, share: 0.66),
            PixelProp(sprite: pine, share: 0.97),
        ],
        clouds: [0.14, 0.58],
        villagers: fourFolk,
        corner: anvil,
        cornerAlt: anvilAlt
    )

    /// 城邦：城牆、城樓、兩座尖塔、柏樹，右下角噴泉
    static let city = PixelDecor(
        tile: rampart,
        far: [
            PixelProp(sprite: spire, share: 0.05),
            PixelProp(sprite: cypress, share: 0.2),
            PixelProp(sprite: cypress, share: 0.27),
            PixelProp(sprite: gatehouse, share: 0.48),
            PixelProp(sprite: cypress, share: 0.7),
            PixelProp(sprite: spire, share: 0.97),
        ],
        clouds: [0.16, 0.6],
        villagers: fourFolk,
        corner: fountain,
        cornerAlt: fountainAlt
    )

    /// 鐵器起的四種村民
    private static let fourFolk = [
        PixelArtSpirits.villager,
        PixelArtSpirits.farmer,
        PixelArtFolk.smith,
        PixelArtFolk.scholar,
    ]

    static let decors: [TribeEra: PixelDecor] = [
        .stone: stone,
        .farming: farming,
        .bronze: bronze,
        .iron: iron,
        .city: city,
    ]

    static func decor(_ era: TribeEra) -> PixelDecor {
        decors[era] ?? stone
    }
}
