/// 鎖定畫面那張卡右邊的營火與兩個村民的格子：一個字一格，「.」不畫，其他字查 LiveTokens.campInks。
/// 格子照 app 的 PixelArtScenery（營火兩拍）、PixelArtSpirits（村民、農夫站著）、PixelArtPoses（舉手）抄，
/// 擴充編不進那幾個檔；兩邊要一起改（LiveLockTests 會查一不一樣）。
enum LiveCampGrid {
    static let fire = [
        "......f.....",
        ".....ff.....",
        ".....fof....",
        "....foof....",
        "...ofowfo...",
        "..rofwwfor..",
        "..rrofforr..",
        "..kBrrrrBk..",
        ".kbBBBBBBbk.",
        "kgGkgGGkgGGk",
        ".kk.kkkk.kk.",
    ]

    static let fireAlt = [
        ".....f...o..",
        ".....ff.....",
        "....fof.....",
        "....foof....",
        "...ofwofo...",
        "..rofwwfor..",
        "..rroffrrr..",
        "..kBrrrrBk..",
        ".kbBBBBBBbk.",
        "kgGkgGGkgGGk",
        ".kk.kkkk.kk.",
    ]

    static let villager = [
        ".kkkkkk.",
        "knhhnnnk",
        "knssssnk",
        "kskssksk",
        ".kssSSk.",
        "kyyyyyYk",
        "sBBBBBBS",
        ".kyyyYk.",
        ".bB..bB.",
        ".kk..kk.",
    ]

    static let villagerRaise = [
        "s......s",
        "s......s",
        "Y.kkkk.Y",
        "YknnnnkY",
        "YnssssnY",
        "YskssksY",
        "YssnnsSY",
        "kyyyyyYk",
        "kBBBBBBk",
        ".kyyyYk.",
        ".bB..bB.",
        ".kk..kk.",
    ]

    static let farmer = [
        "..YyyY..",
        "YyyyyyyY",
        "kossssok",
        "kskssksk",
        ".kssSSk.",
        "kllllLLk",
        "slllllLS",
        ".kllLLk.",
        ".bB..bB.",
        ".kk..kk.",
    ]

    static let farmerRaise = [
        "s......s",
        "s......s",
        "L.YyyY.L",
        "LYyyyyYL",
        "LossssoL",
        "LskssksL",
        "LssnnsSL",
        "kllllLLk",
        "kllllLLk",
        ".kllLLk.",
        ".bB..bB.",
        ".kk..kk.",
    ]
}
