/// 鍛造之神（工作）：石斧 → 窯 → 工坊。T、t 是那條線的標籤色。
enum PixelArtForge {
    /// 石斧：劈在樹樁上，綁繩是標籤色
    static let axe = PixelSprite([
        ".GG.......bb....",
        "GggG......bb....",
        "GgggGGGGGTbb....",
        "GggggggggTbb....",
        "GggggggggTbb....",
        "GgggGGGGGTbb....",
        "GggG......bb....",
        ".GG.......bb....",
        "..........bb....",
        "..........bb....",
        "....BBBBBBbbBB..",
        "...BbbbbbbbbbbB.",
        "...BbBbbbBbbBbB.",
        "...BbBbbbBbbBbB.",
        "..LBBBBBBBBBBBBL",
    ])

    /// 窯：泥土圓頂，裡面燒著火，腰上一圈標籤色
    static let kiln = PixelSprite([
        ".........gg.....",
        "........g..g....",
        ".........g......",
        "......BBBB......",
        "....BBccccBB....",
        "...BccccccccB...",
        "..BTTTTTTTTTTB..",
        "..BccccccccccB..",
        ".BcccckkkkccccB.",
        ".BccckoffokcccB.",
        ".BccckofrfokccB.",
        ".BccckrooorkccB.",
        ".BccckrrrrrkccB.",
        ".BBBBBBBBBBBBBB.",
    ])

    /// 工坊：標籤色屋頂、冒煙的煙囪、門裡有火光
    static let workshop = PixelSprite([
        "...........gg...",
        "..........g.gg..",
        "...........GG...",
        ".......T...GG...",
        "......TTT..GG...",
        ".....TTTTT.GG...",
        "....TTTTTTTGG...",
        "...TTTTTTTTTTT..",
        "..TTTTTTTTTTTTT.",
        ".tttttttttttttt.",
        "..bbbbbbbbbbbb..",
        "..bbwwbbbooobb..",
        "..bbwwbbbofobb..",
        "..bbbbbbbofobb..",
        "..bbbbbbbooobb..",
        "..BBBBBBBBBBBB..",
    ])
}

/// 智慧之神（閱讀）：壁畫 → 結繩記事 → 文字石板。
enum PixelArtWisdom {
    /// 壁畫：岩洞口，石壁上用標籤色畫的記號
    static let mural = PixelSprite([
        ".....GGGGGG.....",
        "...GGggggggGG...",
        "..GggggggggggG..",
        ".GggTgggggTgggG.",
        ".GgTTTggggTTggG.",
        "GgggTgnnnngTgggG",
        "GgggggnnnnnggggG",
        "GggggnnnnnnngggG",
        "GggggnnnnnnngggG",
        "GggggnnnnnnngggG",
        "GGGGGnnnnnnnGGGG",
    ])

    /// 結繩記事：木架上垂著三條繩子，繩結是標籤色
    static let knots = PixelSprite([
        ".bb..........bb.",
        ".BBBBBBBBBBBBBB.",
        ".bb.yy.yy.yy.bb.",
        ".bb.TT.yy.yy.bb.",
        ".bb.yy.TT.yy.bb.",
        ".bb.yy.yy.TT.bb.",
        ".bb.TT.yy.yy.bb.",
        ".bb.yy.TT.yy.bb.",
        ".bb.yy.yy.TT.bb.",
        ".bb....yy.yy.bb.",
        ".bb.......yy.bb.",
        ".bb..........bb.",
        "lbbl........lbbl",
    ])

    /// 文字石板：立著的石板刻了幾行字，頂上一條標籤色
    static let tablet = PixelSprite([
        "....GGGGGGGG....",
        "...GTTTTTTTTG...",
        "...GggggggggG...",
        "...GgkkgkkkgG...",
        "...GggggggggG...",
        "...GgkkkgkkgG...",
        "...GggggggggG...",
        "...GgkgkkkkgG...",
        "...GggggggggG...",
        "...GgkkkkgkgG...",
        "...GggggggggG...",
        "..GGGGGGGGGGGG..",
        ".GggggggggggggG.",
        ".GGGGGGGGGGGGGG.",
    ])
}

/// 星辰之神（學習）：曆法石 → 算數板 → 觀星台。
enum PixelArtStars {
    /// 曆法石：三塊立石，中間那塊刻著標籤色的太陽
    static let sunstone = PixelSprite([
        "......gggg......",
        ".....ggggGG.....",
        ".....ggTTgG.....",
        ".....gTTTTG.....",
        ".....ggTTgG.....",
        ".....gggggG.....",
        ".gg..gggggG..gg.",
        "gggG.gggggG.gggG",
        "gggG.gggggG.gggG",
        "gggG.gggggG.gggG",
        "gggG.gggggG.gggG",
        "GGGGlGGGGGGlGGGG",
    ])

    /// 算數板：木框裡三根桿子，珠子是標籤色
    static let abacus = PixelSprite([
        ".BBBBBBBBBBBBBB.",
        ".BccccccccccccB.",
        ".BTTYTTYYYYTTYB.",
        ".BccccccccccccB.",
        ".BTTYYYYTTYTTYB.",
        ".BccccccccccccB.",
        ".BTTYTTYTTYYYYB.",
        ".BccccccccccccB.",
        ".BBBBBBBBBBBBBB.",
        "..BB........BB..",
        "..BB........BB..",
        ".BBB........BBB.",
    ])

    /// 觀星台：石塔、標籤色圓頂開了一道縫，天上一顆星
    static let observatory = PixelSprite([
        "............f...",
        "...........fff..",
        "......TTTT..f...",
        "....TTTTTTTT....",
        "...TTTTTkkTTT...",
        "...TTTTTkkTTT...",
        "..tttttttttttt..",
        "...gggggggggG...",
        "...ggwggggggG...",
        "...ggwggggggG...",
        "...gggggggggG...",
        "...ggggnnnggG...",
        "...ggggnnnggG...",
        "..GGGGGnnnGGGG..",
    ])
}
