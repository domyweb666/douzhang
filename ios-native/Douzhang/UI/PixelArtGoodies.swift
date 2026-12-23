/// 客人留下的東西（上），照客人的順序第 0 到第 6 位。後七樣在 PixelArtGoodiesMore.swift。
/// 寬 16、高 12 格以內；樹與旗子最高 16 格。不用標籤色 T、t。
enum PixelArtGoodies {
    /// 一副算盤：直的桿子，紅珠子上下錯開，少了兩顆（房子那座是橫桿、有腳）
    static let countBeads = PixelSprite([
        "kkkkkkkkkkkkkkk",
        "kbbbbbbbbbbbbBk",
        "kbrrRccYccrrRBk",
        "kbcYccrrRccYcBk",
        "kBBBBBBBBBBBBBk",
        "kbcYccrrRccYcBk",
        "kbrrRccYccrrRBk",
        "kbcYccrrRccYcBk",
        "kbrrRccYcccYcBk",
        "kbcYccrrRccYcBk",
        "kbrrRccYccrrRBk",
        "kkkkkkkkkkkkkkk",
    ])

    /// 堆得很直的柴：三層長木頭疊得筆直，左邊看得到切面（小東西那堆是小山）
    static let neatLogs = PixelSprite([
        ".kkkkkkkkkkkkkk.",
        "kyyYkbbbBbbbbBBk",
        "kyYykbBbbbbBbBBk",
        "kkkkkkkkkkkkkkkk",
        "kyyYkbbbbBbbbBBk",
        "kyYykbbBbbbbbBBk",
        "kkkkkkkkkkkkkkkk",
        "kyyYkbBbbbbbBBBk",
        "kyYykbbbbBbbbBBk",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 剛從河裡撈起來的斧頭：斜躺著，還在滴水，底下一灘
    static let wetAxe = PixelSprite([
        ".........kkk....",
        "........kiiikk..",
        ".......kbkiiiik.",
        "......kbBkiiiiwk",
        ".....kbBkkIiiiwk",
        "....kbBk.kkIiwk.",
        "...kbBk....kkk..",
        "..kbBk.....q....",
        ".kbBk........q..",
        "kbBk..qqq..q....",
        "kkk.qqwqqqqwqq..",
        ".....QQQQQQQQ...",
    ])

    /// 一小片麥子：三串沉甸甸的麥穗，長在兩個腳印旁邊
    static let wheatPatch = PixelSprite([
        ".....kk.........",
        "....kffk...kk...",
        ".kk.kfYk..kffk..",
        "kffkkyfk..kfYk..",
        "kfYkkfYk..kyfk..",
        "kyfkkyYk..kfYk..",
        "kfYk.kLk..kyYk..",
        "kyYk..L.l..kL...",
        ".kLkl.LlL.l.L...",
        "kkLLkkLLkkLLkkkk",
        "kbbBbbBbbBbnnbBk",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 爬到一半的旗子：尖尖的山，橘色的旗插在半山腰
    static let halfwayFlag = PixelSprite([
        "...........kk...",
        ".kkkkkkk..kwwk..",
        "kfooookb.kwwaAk.",
        ".kkoookb.kwaaAk.",
        "kfooookbkaggGGk.",
        ".kkkkkkbkgggGGGk",
        "......kbkggGgGGk",
        "...kkkkbkgggGGGk",
        "..kagggGggGggGGk",
        "..kaggggggggGGGk",
        ".kagggGggggGgGGk",
        ".kkkkkkkkkkkkkkk",
    ])

    /// 丟在路邊的鐵砧：腰上還綁著繩子，抬它的木棍丟在前面，草長起來了
    static let roadAnvil = PixelSprite([
        "..kkkkkkkkkkkkk.",
        "kkwwiiiiiiiiIIk.",
        "kiiiiiiiiiiiIIk.",
        ".kkkiiiiiiIIkk..",
        "....kyYyYyk.....",
        "....kYyYyYk..l..",
        "l..kiiiiiIIk.l.l",
        "LlkiiiiiiiIIkLlL",
        "kkkkkkkkkkkkkkkk",
        "kybbbbbBbbbbbbBk",
        "kkkkkkkkkkkkkkkk",
        "..l.L....L..l...",
    ])

    /// 空心的樹：上半截斷了，樹幹中間一個大洞（念頭樹洞有葉子、有臉）
    static let hollowTrunk = PixelSprite([
        "..k....kk.....",
        ".kbk..kbBk.k..",
        ".kbbkkbbBkkBk.",
        ".kbbbbbBbBBBk.",
        ".kbBkkkkkbBBk.",
        ".kbknnnnnkBBk.",
        ".kbknnnnnkBBk.",
        ".kbknnnnnkbBk.",
        ".kbBknnnkbBBk.",
        ".kbbBkkkbBbBk.",
        "lkbBbbbBbbBBkl",
        "kbbkbBkbBkbBBk",
        "kkk.kkk.kk.kkk",
    ])
}
