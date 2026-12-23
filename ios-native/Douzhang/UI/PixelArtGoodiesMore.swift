/// 客人留下的東西（下），第 7 到第 13 位。
extension PixelArtGoodies {
    /// 沒有字的旗子：直掛的長白旗，上面什麼都沒寫
    static let blankBanner = PixelSprite([
        ".kk........",
        "kddkkkkkkk.",
        "kbbbbbbbbBk",
        "kbBkkkkkkk.",
        "kbBkwwwwak.",
        "kbBkwwwwAk.",
        "kbBkwwwaAk.",
        "kbBkwwwwAk.",
        "kbBkwwwwakk",
        "kbBkkwwwwAk",
        "kbBk.kwwwAk",
        "kbBk.kwwaAk",
        "kbBk.kkkkkk",
        "kbBk.......",
        "kbBkl......",
        "kkkkLl.....",
    ])

    /// 彎彎的手杖：插在河邊，發了芽
    static let sproutCane = PixelSprite([
        "..l..kkkk.....",
        ".lLlkbbbBk.ll.",
        "..LkbBkkbBkLl.",
        "...kbk..kbBk..",
        "....k...kbBkl.",
        "...ll...kbBLLl",
        "...lLLkkkbBkL.",
        "........kbBk..",
        "....kkkkkbBkk.",
        "..kklllllLLLLk",
        "qqkbbbbBbbBBkq",
        "qwqkkkkkkkkkqq",
    ])

    /// 一根小羽毛：藍的，中間缺一道口，根部一點白絨毛（另外兩根是白的、棕的，也大得多）
    static let tinyFeather = PixelSprite([
        ".kkk.......",
        "kwuukk.....",
        "kuwuuUk....",
        "kuuwuuUk...",
        ".kuuwuuUk..",
        ".kUuuwuUk..",
        "..kUkuwuUk.",
        "...k.kuwUk.",
        "....kwwwwk.",
        ".....kkwwwk",
        ".......kkwk",
        ".........kk",
    ])

    /// 剪尖的樹：上面一個尖錐、下面一顆圓球，剪刀插在旁邊的地上
    static let clippedTree = PixelSprite([
        ".....kk........",
        "....kLk........",
        "...klLk........",
        "...klLLk.......",
        "..kllLLk.......",
        "..klllLLk......",
        ".kkkkkkkkk.....",
        "...kbBk........",
        ".kkklLkkk.i...i",
        "kllllLLLLkik.ki",
        "klllllLLLk.iki.",
        "klllLLLLLk..k..",
        ".kkLLLLkk.rr.rr",
        "...kbBk...rkrkr",
        "l..kbBk.l.rr.rr",
        "LllkkkklLLl..lL",
    ])

    /// 接起來的石拱門：左半白、右半灰，中間塞一顆紅石頭
    static let gluedArch = PixelSprite([
        "....kkkeekkk....",
        "..kkaakeEkgGkk..",
        ".kaaaakeEkgggGk.",
        ".kaaAkkeEkkgGGk.",
        "kaaAkk.kk.kkggGk",
        "kAAAk......kGGGk",
        "kaaAk......kggGk",
        "kaaAk......kggGk",
        "kAAAk......kGGGk",
        "kaaAk......kggGk",
        "kaaAk......kggGk",
        "kkkkk......kkkkk",
    ])

    /// 一座舊窯：瓶子形狀的磚窯，長了藤、裂了一道，熄火的洞口留著一個碗
    static let oldKiln = PixelSprite([
        ".....kkkk.....",
        ".....knnk.....",
        "....kkkkkk....",
        "...lLeeeEEk...",
        "..klLeeekEEk..",
        ".klLeeeekEEEk.",
        ".kLeeeeekeEEk.",
        "klLeekkkkeEEEk",
        "kLeeknnnnkeEEk",
        "keeknwwwwnkEEk",
        "kEekknwwnkkEEk",
        "kkkkkkkkkkkkkk",
    ])

    /// 光禿禿的樹：白皮的樹，樹枝一枝一枝往外伸，沒有葉子（場景那棵是褐色的）
    static let snowlessTree = PixelSprite([
        "...k......k.....",
        "..kAk....kAk.k..",
        "..kAAk...kAkkAk.",
        "...kAAk.kAAkAAk.",
        ".k..kAAkkAkAAk..",
        "kAk..kAAkAAAk...",
        "kAAkkkaAAAkkk...",
        ".kAAAkaAkkkAAk..",
        "..kkAAaAkkAAk...",
        "....kkaAAAAk....",
        ".....kaAkkk.....",
        ".....kGAk.......",
        ".....kaAk.......",
        ".....kaGk.......",
        ".....kaAk.......",
        "....kaaAAk......",
    ])

    /// 照客人的順序，第 0 到第 13 位
    static let all: [PixelSprite] = [
        countBeads, neatLogs, wetAxe, wheatPatch, halfwayFlag, roadAnvil, hollowTrunk,
        blankBanner, sproutCane, tinyFeather, clippedTree, gluedArch, oldKiln, snowlessTree,
    ]
}
