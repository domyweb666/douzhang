/// 村民想到的新建築（上）：雞舍、推車棚、木工棚、鼓樓、畫圖的屋子。其他四棟在 PixelArtCraftsMore.swift。
/// 尺寸跟標籤的房子同一套（寬 18、高 20 格以內）。不用標籤色 T、t：這九棟什麼標籤的物資都收。
enum PixelArtCrafts {
    /// 雞舍：架高的小木屋，稻草頂上站一隻母雞，門裡還有一隻；斜板旁邊一隻小雞
    static let coop = PixelSprite([
        "...........rr.....",
        ".......k..kwwk....",
        "......kwkkwwkwo...",
        "......kwwwwwwk....",
        ".kkkkkkkwwwAkkkkk.",
        "kyyyYyyykkkkyyyYYk",
        "kYyyyyYyyyyYyyyYYk",
        "kkkkkkkkkkkkkkkkkk",
        "..kbbkkkkkkkbbBk..",
        "..kBbknnrrnkBbBk..",
        "..kbbknwwkokbbBk..",
        "..kbbkwwwwnkbBBk..",
        "..kkkkkkkkkkkkkk..",
        "..kbBk......kBk...",
        ".kbBk...kk..kBk...",
        "kbBk...kfkk.kBk...",
        "kkk....kffo.kkk...",
    ])

    /// 推車棚：一邊高一邊低的瓦棚，泥牆前面停一輛裝滿布袋的車，中間一個大輪子
    static let cartShed = PixelSprite([
        "kkkkkk............",
        "keeeeekkkkkk......",
        "kEEeeeeeeeeekkkkk.",
        "kkkEEEEeeeeeeeeeek",
        ".kBkkkkEEEEEEeeeek",
        ".kBcAAAkkkkkkEEEEk",
        ".kBcccccccAAkkkkkk",
        ".kBckkkcckkkcccABk",
        ".kBkyyYkkyyYkccABk",
        "kkkyyyYkyyyYYkkkBk",
        "kbbbbbbbbbbbbbBkBk",
        "kBBBBBkkkkkBBBBkBk",
        ".kkkkkgggggkkkkkBk",
        ".kBckgyyBYYgkccABk",
        ".kBckgBBkBBgkccABk",
        ".kBckgyyBYYgkccABk",
        ".kkkkkgggggkkkkkkk",
        "......kkkkk.......",
    ])

    /// 木工棚：長青苔的斜頂下掛一把大鋸子，鋸木架上一根圓木，地上一堆木屑
    static let woodShed = PixelSprite([
        "........kk........",
        "......kkllkk......",
        "....kkllllLLkk....",
        "..kkllLllllLLLkk..",
        "kkllllllLlllLLLLkk",
        "kLLLLLLLLLLLLLLLLk",
        "kkkkkkkkkkkkkkkkkk",
        ".kbkwwiiiiiikookk.",
        ".kbkiiiiiiiiokokk.",
        ".kbkikikikikkookk.",
        ".kbknknknknnnnkBk.",
        ".kkkkkkkkkkkkkkkkk",
        "kyYykbbbbBbbbbbBBk",
        "kYyYkbbBbbbbBbBBBk",
        ".kkkkkkkkkkkkkkkkk",
        ".kbkknbBnnnbBnkBk.",
        ".kbkffnBbnBbnffBk.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 鼓樓：石頭底座、藍瓦翹角的亭子，正中間一面大紅鼓
    static let drumTower = PixelSprite([
        "........kk........",
        ".......kddk.......",
        "k.....kkuukk.....k",
        "kk..kkuuUuuUkk..kk",
        "kukkuuuuUuuuUUkkUk",
        ".kUUUUUUUUUUUUUUk.",
        "..kkkkkkkkkkkkkk..",
        "..kbk.kkkkkk.kBk..",
        "..kbkkrrrrrRkkBk..",
        "..kbkrrccccRRkBk..",
        "..kbkrcwccccRkBk..",
        "..kbkrccddccRkBk..",
        "..kbkrccddcSRkBk..",
        "..kbkrrccSSRRkBk..",
        "..kbkkrRRRRRkkBk..",
        ".kkkkkkkkkkkkkkkk.",
        ".kdbbdbbddbbdbbdk.",
        ".kkkkkkkkkkkkkkkk.",
        "..kaggGgkkggGgGk..",
        "..kkkkkknnkkkkkk..",
    ])

    /// 畫圖的屋子：平頂的兩層土屋，白牆上畫了太陽、紅鹿、花與水，旁邊架一把梯子
    static let paintHouse = PixelSprite([
        "..kkkkkkkkkkkk....",
        "..krfrfrfrfrRk....",
        "..kaaaaaaaaaAkkkkk",
        "..kapapakkkkAkbkBk",
        "..kapdpakffkAkbbBk",
        "..kaalaakfokAkbkBk",
        "kkkkkkkkkkkkkkbbBk",
        "kuwuwuwuwuwuwkbkBk",
        "kaaaaaaaaaaaakbbBk",
        "kffaararakkkkkbkBk",
        "kfoaarrraknnkkbbBk",
        "kaaaaarrrknnkkbkBk",
        "karrrrrraknnkkbbBk",
        "kurrrrraaknbkkbkBk",
        "kUraaaraaknnkkbbBk",
        "kkkkkkkkkkkkkkkkkk",
    ])
}

extension PixelArt {
    /// 村民想到的新建築各是哪一張
    static func craft(_ kind: CraftKind) -> PixelSprite {
        switch kind {
        case .coop: PixelArtCrafts.coop
        case .cart: PixelArtCrafts.cartShed
        case .wood: PixelArtCrafts.woodShed
        case .drums: PixelArtCrafts.drumTower
        case .paint: PixelArtCrafts.paintHouse
        case .stall: PixelArtCrafts.trailStall
        case .bath: PixelArtCrafts.bathhouse
        case .books: PixelArtCrafts.storyHall
        case .sun: PixelArtCrafts.sunDeck
        }
    }

    /// 第幾位客人留下的東西。沒有這一位就畫紮營那張，不當掉
    static func goody(_ who: Int) -> PixelSprite {
        let line = PixelArtGoodies.all
        return line.indices.contains(who) ? line[who] : camp()
    }

    /// 據點：0 帳篷、1 草屋、2 石頭屋。超出範圍的拉回最近的那一級
    static func camp(level: Int) -> PixelSprite {
        switch level {
        case ...0: PixelArtSmalls.tent
        case 1: PixelArtNameless.hut
        default: PixelArtNameless.stonehouse
        }
    }
}
