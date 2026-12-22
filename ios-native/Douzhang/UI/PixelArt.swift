/// 像素圖總表：哪位神的第幾棟與小東西、哪種精怪、學會之後的儀式、村民的長相與姿勢，各是哪一張。
enum PixelArt {
    /// 每位神五棟，照那條線的先後（第 1 到第 5 棟）
    static let buildings: [TribeGod: [PixelSprite]] = [
        .forge: PixelArtForge.all,
        .wisdom: PixelArtWisdom.all,
        .stars: PixelArtStars.all,
        .strength: PixelArtStrength.all,
        .earth: PixelArtEarth.all,
        .nameless: PixelArtNameless.all,
    ]

    /// 無名之神的五棟；表上找不到的神也畫這五棟
    static let homes = PixelArtNameless.all

    static let spirits: [TribeSpiritKind: PixelSprite] = [
        .chatter: PixelArtSpirits.chatter,
        .knocker: PixelArtSpirits.knocker,
    ]

    /// 精怪的另一格動作：嘰喳鳥拍翅、敲門小鬼敲出去
    static let spiritSteps: [TribeSpiritKind: PixelSprite] = [
        .chatter: PixelArtSpirits.chatterAlt,
        .knocker: PixelArtSpirits.knockerAlt,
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
            + PixelArtSmalls.all + PixelArtPoses.all + PixelArtFolk.all
    }

    /// tier 0 是小東西，其他是那條線的第幾棟。表上找不到的神畫陶罐。
    static func thing(_ god: TribeGod, tier: Int) -> PixelSprite {
        guard tier == 0 else { return building(god, tier: tier) }
        return smalls[god] ?? PixelArtSmalls.pot
    }

    /// 第幾個村民、什麼姿勢是哪張圖。looks 是這個時代有幾種長相（石器 1、農耕與青銅 2、鐵器與城邦 4），
    /// 照 index 輪著排：村民、農夫、鐵匠、書生。
    /// step＝走路的第二格（另一隻腳）；舉手、彎腰不看它。
    static func folk(
        _ index: Int,
        pose: PixelPose,
        step: Bool = false,
        looks: Int = 2
    ) -> PixelSprite {
        let table = PixelArtFolk.looks
        let kinds = max(1, min(looks, table.count))
        let seat = (index % kinds + kinds) % kinds
        guard table.indices.contains(seat) else { return PixelArtSpirits.villager }
        let look = table[seat]
        switch pose {
        case .walk:
            return step ? look.step : look.walk
        case .raise:
            return look.raise
        case .bow:
            return look.bow
        }
    }

    /// 這個時代村民有幾種長相：那個時代的佈景列了幾種就是幾種
    static func folkLooks(_ era: TribeEra) -> Int {
        max(1, PixelArtScenery.decor(era).villagers.count)
    }

    /// tier 是第幾棟（1 到 5）；超出範圍的拉回最近的那一棟。
    static func building(_ god: TribeGod, tier: Int) -> PixelSprite {
        let line = buildings[god] ?? homes
        let index = min(max(tier, 1), line.count) - 1
        return line.indices.contains(index) ? line[index] : PixelArtNameless.hut
    }

    /// 精怪。step＝另一格動作；兩格同寬同高
    static func spirit(_ kind: TribeSpiritKind, step: Bool = false) -> PixelSprite? {
        step ? spiritSteps[kind] : spirits[kind]
    }

    static func ritual(_ kind: TribeSpiritKind) -> PixelSprite? {
        rituals[kind]
    }
}
