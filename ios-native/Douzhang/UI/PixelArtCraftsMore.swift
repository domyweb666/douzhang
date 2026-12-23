/// 村民想到的新建築（下）：換乾糧的攤子、澡堂、講古的大屋、看太陽的高台。
extension PixelArtCrafts {
    /// 換乾糧的攤子：一把藍白大傘，傘下掛肉乾，檯子上擺麵餅與一袋穀子
    static let trailStall = PixelSprite([
        "........kk........",
        "......kkuukk......",
        "....kkwwuuwwkk....",
        "..kkuwwwuuwwwukk..",
        ".kuuuwwwuuwwwuuUk.",
        "kuuuwwwwuuwwwwuUUk",
        "kUUkAAAkUUkAAAkUUk",
        ".kk.kkk.kk.kkk.kk.",
        "...R.R..bB..R.R...",
        "...R.R..bB..R.R...",
        "..kkkkk.bB.kkkk...",
        ".kyoyoYkbBkccccSk.",
        "kkkkkkkkkkkkkkkkkk",
        "kbbbbBbbbbbBbbbbBk",
        "kkkkkkkkkkkkkkkkkk",
        ".kBk..........kBk.",
        ".kBk..........kBk.",
    ])

    /// 澡堂：青瓦頂冒著熱氣，藍門簾後面走出來就是池子，兩個人泡到只剩頭
    static let bathhouse = PixelSprite([
        "...ww....ww....ww.",
        "..wwg...wwg...wwg.",
        "...ww....ww....ww.",
        "....ww....ww....w.",
        "..kkkkkkkkkkkkkk..",
        ".kqqqQqqqQqqqQqQk.",
        "kqqQqqqQqqqQqqQQQk",
        "kQQQQQQQQQQQQQQQQk",
        ".kkkkkkkkkkkkkkkk.",
        ".kbUUUkUwwUkUUUBk.",
        ".kbUUUkwUUwkUUUBk.",
        ".kbkkkkUwwUkkkkBk.",
        "kkkkhhhhkkyyyykkkk",
        "kagkskskwqskskqgGk",
        "kgqqssssqqssssqqGk",
        "kGgqqqqwqqqqqqqgGk",
        ".kkGGggGGggGGgGkk.",
        "...kkkkkkkkkkkk...",
    ])

    /// 講古的大屋：紫色大斜頂，山牆上掛一本翻開的書；門裡燈火通明，一個人張開手在講，兩邊坐著人聽
    static let storyHall = PixelSprite([
        ".......kkkk.......",
        ".......kfok.......",
        "......kkkkkk......",
        ".....kPppppPk.....",
        "....kPpyyyypPk....",
        "...kPpyyyyyypPk...",
        "..kPpkkkkkkkkpPk..",
        ".kPpykwwAAwwkypPk.",
        ".kPpykGGAAGGkypPk.",
        "kPpyykwwAAwwkyypPk",
        "kPpyykGGAAGGkyypPk",
        "kkkkkkkkkkkkkkkkkk",
        ".kbkffffhhffffkBk.",
        ".kbkffffssffffkBk.",
        ".kbkffsuuuusffkBk.",
        ".kbkffffuuffffkBk.",
        ".kbkhhffUUffyykBk.",
        ".kbkhhhfUUfyyykBk.",
        ".kbkrrrkkkklllkBk.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 看太陽的高台：三層石台一條長樓梯，頂上立著一面金色的太陽
    static let sunDeck = PixelSprite([
        "........ff........",
        "....f..kkkk..f....",
        ".....kkffffkk.....",
        ".....kfwffook.....",
        "...f.kffffook.f...",
        ".....kfffoomk.....",
        ".....kkooomkk.....",
        ".......kkkk.......",
        ".....kkkMMkkk.....",
        ".....kaaYYAAk.....",
        ".....kaayyAAk.....",
        "...kkkkkYYkkkkk...",
        "...kaaakyykAAAk...",
        "...kaAakYYkAaAk...",
        ".kkkkkkkyykkkkkkk.",
        ".kaaaaakYYkAAAAAk.",
        ".kaAaaAkyykAaAAAk.",
        "kkkkkkkkYYkkkkkkkk",
        "kaaaaaakyykAAAAAAk",
        "kkkkkkkkkkkkkkkkkk",
    ])

    /// 照 CraftKind 的順序
    static let all: [PixelSprite] = [
        coop, cartShed, woodShed, drumTower, paintHouse,
        trailStall, bathhouse, storyHall, sunDeck,
    ]
}
