/// 森林帶回來的八樣，all 照編號排。每樣最寬 16、最高 12 格；外緣一圈墨色，光從左上來，右邊與下面暗。
enum PixelArtFindsForest {
    /// 會認路的狗：身體朝右、尾巴翹著，頭轉過來看人跟上了沒
    static let dog = PixelSprite([
        ".........kk..kk.",
        "kk......kBbkkbBk",
        "kbk.....kBbbbbBk",
        ".kbk....kbkbbkbk",
        ".kbk....kbwkkwBk",
        ".kbkkkkkkkwwwwk.",
        "..kbbbbbbbkrrk..",
        "..kbbbbbbbbbBk..",
        "..kbbbbbbbbBBk..",
        "..kbBkkkkkbBBk..",
        "..kbBk...kbkBk..",
        "..kkkk...kkkkk..",
    ])

    /// 空鳥巢：樹枝亂插的大巢，裡面是空的
    static let nest = PixelSprite([
        "k.k..........k..",
        ".kbkkkkkkkkkkbkk",
        ".kkbynnnnnnybkk.",
        "kkbnnnnnnnnnnBkk",
        "kyBbbnnnnnnbBBYk",
        "kbyyBbbyybbByyBk",
        ".kBbyyBBbyyBbBk.",
        "kkkyBbbyyBbbYkkk",
        "...kkBBbbBBkk...",
        ".....kkkkkk.....",
    ])

    /// 迷路的旅人：連帽斗篷，手上一根長杖
    static let traveler = PixelSprite([
        "..kkkkk...kk",
        ".kuUUUUk.kbk",
        "kuUkkkUUkkbk",
        "kuksssSUkkbk",
        "kukskskUkkbk",
        ".kuSssSUkkbk",
        ".kkUUUUkkssk",
        "kuuUUUUUUkbk",
        "kuuUUUUUkkbk",
        "kuUUUUUUUkbk",
        "kuUUUUUUUkbk",
        ".kkkkkkkk.k.",
    ])

    /// 蛾群：圍著火飛成一圈
    static let moths = PixelSprite([
        ".....ww.ww......",
        ".....AwkwA......",
        "......AkA.......",
        "ww.ww......ww.ww",
        "AwkwA..r...AwkwA",
        ".AkA..rr....AkA.",
        "......roor......",
        ".....rofor......",
        ".ww.wwofo.ww.ww.",
        ".AwkwA.k..AwkwA.",
        "..AkA..b...AkA..",
        ".......k........",
    ])

    /// 老果樹：矮而寬，掛滿紅果，地上掉了一顆
    static let fruitTree = PixelSprite([
        "....kkkkkkkk....",
        "..kklllllllLkk..",
        ".kllrrllllrrLLk.",
        "kllLrrlrrlrrlLLk",
        "kllllllrrlllLLLk",
        "klrrlLllllrrLLLk",
        "kLrrLLlrrLrrLLk.",
        ".kkLLLLrrLLLkk..",
        "...kkkkbBkkk....",
        "......kbBk...kk.",
        ".....kbbBBk.krrk",
        "....kkkkkkkk.kk.",
    ])

    /// 藤蔓底下的石門：兩扇石門關著，藤從上面垂下來
    static let stoneDoor = PixelSprite([
        "...kkkkkkkkk...",
        ".kkgllggglgGkk.",
        "kagLlkkkkkLlGGk",
        "kglkkaakggkkLGk",
        "kgkaaagkgggGkGk",
        "klkaggdkdggGkGk",
        "kLkaggdkdggGkGk",
        "kgkagggkgggGklk",
        "kgkagggkggGGkLk",
        "klkagggkggGGkGk",
        "klkgggGkgGGGklk",
        "kkkkkkkkkkkkkkk",
    ])

    /// 蜂蜜：一層一層的蜂巢，底下滴著蜜，旁邊一隻蜜蜂
    static let honey = PixelSprite([
        ".....kbk......",
        "...kkkbkkk....",
        "..kyyyyyyYk...",
        "..kYYYYYYYk...",
        ".kyyyyyyyyYk..",
        ".kYYYnnYYYYk..",
        ".kyyknnkyyYkww",
        ".kYYYYYYYYYkfk",
        "..kyoooyoYk.kf",
        "...kkokkokk...",
        ".....o..d.....",
        ".....d........",
    ])

    /// 口渴的小鹿：蹲著，背上有白點，兩隻大耳朵
    static let fawn = PixelSprite([
        "........kk...kk.",
        "........kbk.kbk.",
        ".........kbkbk..",
        ".........kbbbkk.",
        ".........kbkbbbk",
        "..kkkkkkkkbbbwnk",
        ".kbwbbwbbbbbkkk.",
        "kwbbbbbbwbbBk...",
        "kbbwbbwbbbbBk...",
        "kBbbbbbbbbBBkk..",
        ".kBBkkkkkkBbbBk.",
        "..kkk....kkkkk..",
    ])

    static let all: [PixelSprite] = [
        dog, traveler, fruitTree, honey, nest, moths, stoneDoor, fawn,
    ]
}
