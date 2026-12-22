/// 村民拜的時候的兩格：舉手、彎腰。跟 PixelArtSpirits 的 villager、farmer 同寬，
/// 畫的時候腳對齊，所以舉手那格往上多兩列、彎腰那格矮三列，來回換就是一拜。
/// 鐵匠與書生的在 PixelArtFolk.swift。
enum PixelArtPoses {
    /// 舉手：兩隻手伸過頭頂，張著嘴
    static let villagerRaise = PixelSprite([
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
    ])

    /// 彎腰：頭低下去只看得到頭頂，兩隻手垂到身體兩邊
    static let villagerBow = PixelSprite([
        ".kkkkkk.",
        "knhhnnnk",
        "knnnnnnk",
        "kyyyyyYk",
        "sBBBBBBS",
        ".bB..bB.",
        ".kk..kk.",
    ])

    static let farmerRaise = PixelSprite([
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
    ])

    /// 彎腰：只看得到草帽的頂
    static let farmerBow = PixelSprite([
        "..YyyY..",
        "YyyyyyyY",
        "kYyyyyYk",
        "kllllLLk",
        "slllllLS",
        ".bB..bB.",
        ".kk..kk.",
    ])

    static let all = [villagerRaise, villagerBow, farmerRaise, farmerBow]
}
