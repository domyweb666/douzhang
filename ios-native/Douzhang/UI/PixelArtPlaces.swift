/// 四種地形各一張小圖（最寬 18、最高 14 格），與沒走到就紮營的那一張。
enum PixelArtPlaces {
    /// 河邊：河從遠處彎過來，兩岸是草與蘆葦
    static let river = PixelSprite([
        "..kkkkkkkkkkkkkk..",
        ".kllllllllkqqkllk.",
        "klllllllkkqqkllLLk",
        "kllyllkkqwqkllllLk",
        "klkBkkqqqqkllllLLk",
        "klkBkqwqqkllllyllk",
        "klkkqqqqqqkkllBlLk",
        "kllkqqqqwqqqkkBlLk",
        "klllkkQqqqqqqqkkLk",
        "klLlllkkQqqwwqqqkk",
        "kLlllLllkkQqqqqqQk",
        "kLLlllLLllkkQQqqQk",
        ".kLLLLLLLLLLkkQQk.",
        "..kkkkkkkkkkkkkk..",
    ])

    /// 森林：前面一棵大的、後面兩棵小的
    static let forest = PixelSprite([
        "........kk........",
        ".......kllk.......",
        "...kk..kllk..kk...",
        "..kLLkkllLLkkLLk..",
        "..kLLkkllLLkkLLk..",
        ".kLLLkllllLLkLLLk.",
        ".kLLkkkllLLkkkLLk.",
        "kLLLLkllllLLkLLLLk",
        "kLLLkllllLLLLkLLLk",
        "kkkkkkkllLLkkkkkkk",
        ".kBkkllllLLLLkkBk.",
        ".kBkkkkkkkkkkkkBk.",
        ".kBk...kbBk...kBk.",
        ".kkk...kkkk...kkk.",
    ])

    /// 山上：一高一低兩座雪山
    static let mountain = PixelSprite([
        "......kk..........",
        ".....kwwk.........",
        "....kwwwuk........",
        "...kwwwwuuk..kk...",
        "...kwgwwGuk.kwuk..",
        "..kggggwGGGkwwuuk.",
        "..kgggggGGGkwgwGk.",
        ".kggagggGGGGkggGGk",
        ".kgagggGGGGGkgGGGk",
        "kggagggGGGGGGkGGGk",
        "kgaggggGGGGGGkGGGk",
        "kgggggGGGGGGGGkGGk",
        "klllLlllLLlllLLLLk",
        "kkkkkkkkkkkkkkkkkk",
    ])

    /// 草地：天邊一朵雲，地上開著小白花
    static let meadow = PixelSprite([
        "..kkkkkkkkkkkkkk..",
        ".kuuuuuuuuuuwwuuk.",
        "kuffuuuuuuuwwwwuuk",
        "kuffuuuuuuuuuuuuuk",
        "kuuuuuuuuuuuuuuuuk",
        "kLLLLuuuuuuuuLLLLk",
        "kllllLLLLLLLLllllk",
        "klwlllllllLlllwllk",
        "kwfwlllLllllllllLk",
        "klwlllllllLwlllLLk",
        "kllllLllllwfwllLLk",
        "kLllwlllllLwllLLLk",
        ".kLwfwLLllLLLLLLk.",
        "..kkkkkkkkkkkkkk..",
    ])

    /// 紮營：小帳篷旁邊生一堆火
    static let camp = PixelSprite([
        "....bk.kb.......",
        ".....kbk........",
        "....kcSBk.......",
        "....kcSBk....r..",
        "...kccSSBk..rr..",
        "...kcknSBk..ror.",
        "..kccknnSBkrofrr",
        "..kccknnSBkrofor",
        ".kccknnnSSBkofok",
        ".kccknnnSSBkbkBk",
        "kcccknnnSSSBkBbk",
        "kkkkkkkkkkkkkkkk",
    ])

    static let all: [PixelSprite] = [river, forest, mountain, meadow, camp]
}
