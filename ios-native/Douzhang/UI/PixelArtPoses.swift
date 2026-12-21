/// 村民拜的時候的兩格：舉手、彎腰。跟 PixelArtSpirits 的 villager、farmer 同寬，
/// 畫的時候腳對齊，所以舉手那格往上多兩列、彎腰那格矮三列，來回換就是一拜。
enum PixelArtPoses {
    /// 舉手：兩隻手伸過頭頂，張著嘴
    static let villagerRaise = PixelSprite([
        "s......s",
        "s......s",
        "y.nnnn.y",
        "ynnnnnny",
        "yssssssy",
        "yskssksy",
        "yssnnssy",
        "yyyyyyyy",
        ".yyyyyy.",
        ".yyyyyy.",
        ".bb..bb.",
        ".BB..BB.",
    ])

    /// 彎腰：頭低下去只看得到頭頂，兩隻手垂到身體兩邊
    static let villagerBow = PixelSprite([
        "..nnnn..",
        ".nnnnnn.",
        ".nssssn.",
        "yyyyyyyy",
        "syyyyyys",
        ".bb..bb.",
        ".BB..BB.",
    ])

    static let farmerRaise = PixelSprite([
        "s......s",
        "s......s",
        "l.oooo.l",
        "looooool",
        "lssssssl",
        "lskssksl",
        "lssnnssl",
        "llllllll",
        ".llllll.",
        ".llllll.",
        ".bb..bb.",
        ".BB..BB.",
    ])

    static let farmerBow = PixelSprite([
        "..oooo..",
        ".oooooo.",
        ".osssso.",
        "llllllll",
        "slllllls",
        ".bb..bb.",
        ".BB..BB.",
    ])

    static let all = [villagerRaise, villagerBow, farmerRaise, farmerBow]
}
