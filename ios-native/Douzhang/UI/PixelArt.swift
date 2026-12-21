/// 像素圖總表：哪位神的第幾棟與小東西、哪種精怪、學會之後的儀式、村民的姿勢，各是哪一張。
enum PixelArt {
    /// 每位神三棟，照時代先後（第 1、2、3 棟）
    static let buildings: [TribeGod: [PixelSprite]] = [
        .forge: [PixelArtForge.axe, PixelArtForge.kiln, PixelArtForge.workshop],
        .wisdom: [PixelArtWisdom.mural, PixelArtWisdom.knots, PixelArtWisdom.tablet],
        .stars: [PixelArtStars.sunstone, PixelArtStars.abacus, PixelArtStars.observatory],
        .strength: [PixelArtStrength.range, PixelArtStrength.stable, PixelArtStrength.arena],
        .earth: [PixelArtEarth.field, PixelArtEarth.well, PixelArtEarth.barn],
        .nameless: homes,
    ]

    /// 無名之神的三棟；表上找不到的神也畫這三棟
    static let homes = [
        PixelArtNameless.hut,
        PixelArtNameless.longhouse,
        PixelArtNameless.stonehouse,
    ]

    static let spirits: [TribeSpiritKind: PixelSprite] = [
        .chatter: PixelArtSpirits.chatter,
        .knocker: PixelArtSpirits.knocker,
    ]

    /// 滿 10 次之後：嘰喳鳥換成念頭樹洞、敲門小鬼換成守門人
    static let rituals: [TribeSpiritKind: PixelSprite] = [
        .chatter: PixelArtSpirits.hollow,
        .knocker: PixelArtSpirits.gatekeeper,
    ]

    /// 每位神一樣小東西（tier 0）：石堆與麥田沿用場景小物
    static let smalls: [TribeGod: PixelSprite] = [
        .earth: PixelArtScenery.wheat,
        .forge: PixelArtScenery.rock,
        .wisdom: PixelArtSmalls.totem,
        .stars: PixelArtSmalls.woodpile,
        .strength: PixelArtSmalls.tent,
        .nameless: PixelArtSmalls.pot,
    ]

    /// 全部的圖（測試逐張查）
    static var all: [PixelSprite] {
        buildings.values.flatMap { $0 } + PixelArtSpirits.all + PixelArtScenery.all
            + PixelArtSmalls.all + PixelArtPoses.all
    }

    /// tier 0 是小東西，其他是那條線的第幾棟。表上找不到的神畫陶罐。
    static func thing(_ god: TribeGod, tier: Int) -> PixelSprite {
        guard tier == 0 else { return building(god, tier: tier) }
        return smalls[god] ?? PixelArtSmalls.pot
    }

    /// 第幾個村民、什麼姿勢是哪張圖：雙數是深色頭髮的，單數是橘色頭髮的。
    static func folk(_ index: Int, pose: PixelPose) -> PixelSprite {
        let odd = index % 2 != 0
        switch pose {
        case .walk:
            return odd ? PixelArtSpirits.farmer : PixelArtSpirits.villager
        case .raise:
            return odd ? PixelArtPoses.farmerRaise : PixelArtPoses.villagerRaise
        case .bow:
            return odd ? PixelArtPoses.farmerBow : PixelArtPoses.villagerBow
        }
    }

    /// tier 是第幾棟（1 到 3）；超出範圍的拉回最近的那一棟。
    static func building(_ god: TribeGod, tier: Int) -> PixelSprite {
        let line = buildings[god] ?? homes
        let index = min(max(tier, 1), line.count) - 1
        return line.indices.contains(index) ? line[index] : PixelArtNameless.hut
    }

    static func spirit(_ kind: TribeSpiritKind) -> PixelSprite? {
        spirits[kind]
    }

    static func ritual(_ kind: TribeSpiritKind) -> PixelSprite? {
        rituals[kind]
    }
}
