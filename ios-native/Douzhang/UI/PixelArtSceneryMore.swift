/// 鐵器時代的場景小物：木柵、瞭望塔、遠山、松樹、鐵砧。
extension PixelArtScenery {
    /// 鋪滿的木柵：一根一根削尖的木頭，中間一道繩子
    static let palisade = PixelSprite([
        "..k...k.",
        ".kbk.kbk",
        "kbbBkbbB",
        "kbbBkbbB",
        "YyyyYyyy",
        "kbbBkbbB",
        "kbBBkbBB",
        "kbBBkbBB",
        "kBBBkBBB",
    ])

    /// 瞭望塔：尖頂、有欄杆的台子、四根腳交叉撐著
    static let watchtower = PixelSprite([
        ".....kk.....",
        "....kbBk....",
        "...kbbBBk...",
        "..kbbbBBBk..",
        ".kbbbbBBBBk.",
        "kkkkkkkkkkkk",
        ".kb..of..Bk.",
        ".kb..ro..Bk.",
        "kkkkkkkkkkkk",
        "kbybybybyBBk",
        "kkkkkkkkkkkk",
        "..kb....Bk..",
        "..kbB..BBk..",
        "..kb.BB.Bk..",
        "..kb.BB.Bk..",
        "..kbB..BBk..",
        "..kb....Bk..",
        "..kbB..BBk..",
        "..kb.BB.Bk..",
        "..kbB..BBk..",
        "..kb....Bk..",
        "..kb....Bk..",
    ])

    /// 遠山：兩座、山頂有雪。下面九列空著，讓木柵擋在前面（遠處的東西畫在木柵之後）
    static let mountain = PixelSprite([
        "...........kk.......................",
        "..........kaAk......................",
        ".........kaaAAk.....................",
        "........kaaaaAAk........kk..........",
        ".......kaiaaiAAIk......kaAk.........",
        ".......kiiaiiIAIIk....kaaAAk........",
        "......kiiiiiiIIIIIk..kaiaAAIk.......",
        ".....kiiiiiiiIIIIIIkkiiiiIAIIk......",
        "....kiiiiiiiiIIIIIIIkiiiiIIIIIk.....",
        "....kiiiIiiiiIIIIIIIIkiiiIIIIIIk....",
        "...kiiiiiiiiiIIIIIIIIIkiiIIIIIIIk...",
        "..kiiIiiiiiiiIIIIiIIIIIkiIIIIIIIIk..",
        ".kiiiiiiiiiiiIIIIIIIIIIIkIIIIiIIIIk.",
        ".kiiiiiiiIiiiIIIIIIIIIIIIIIIIIIIIIIk",
        "kiiiiiiiiiiiiIIIIIIIIIIIIIIIIIIIIIIk",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
    ])

    /// 松樹：三層
    static let pine = PixelSprite([
        "....kk....",
        "...klLk...",
        "..klLLLk..",
        ".kllLLLLk.",
        "..kklLkk..",
        "..klLLLk..",
        ".kllLLLLk.",
        "kllLLLLLLk",
        ".kkklLkkk.",
        ".kllLLLLk.",
        "kllLLLLLLk",
        "kkkkbBkkkk",
        "...kbBk...",
        "...kbBk...",
        "...kbBk...",
    ])

    /// 鐵砧：擺在木樁上，上面一塊燒紅的鐵
    static let anvil = PixelSprite([
        "....g.........",
        ".....g........",
        "..kkkookkkkkk.",
        ".kiiwiiiiiiIIk",
        "..kkiiiiiIIkk.",
        "....kiiIIk....",
        "...kiiiiIIk...",
        "..kkkkkkkkkk..",
        "..kbbBbbBbBk..",
        "..kbBbbBbBBk..",
        "..kBBBBBBBBk..",
    ])

    /// 另一拍：敲出火星
    static let anvilAlt = PixelSprite([
        "..f......o....",
        "....o..f....f.",
        "..kkkffkkkkkk.",
        ".kiiwwwiiiiIIk",
        "..kkiiiiiIIkk.",
        "....kiiIIk....",
        "...kiiiiIIk...",
        "..kkkkkkkkkk..",
        "..kbbBbbBbBk..",
        "..kbBbbBbBBk..",
        "..kBBBBBBBBk..",
    ])

    static let ironThings = [palisade, watchtower, mountain, pine, anvil, anvilAlt]
}

/// 城邦時代的場景小物：城牆、城樓、尖塔、柏樹、噴泉。
extension PixelArtScenery {
    /// 鋪滿的城牆：白石、垛口、一道瓦色的腰線、射箭的縫
    static let rampart = PixelSprite([
        "kkkkk...kkkkk...",
        "kaaAk...kaaAk...",
        "kaaAkkkkkaaAkkkk",
        "eeeEeeeEeeeEeeeE",
        "aaaAaaaAaaaAaaaA",
        "aaaAaaaAaaaAaaaA",
        "AAAAAAAAAAAAAAAA",
        "aAaaaAaknaAaaaAa",
        "aAaaaAaknaAaaaAa",
        "AAAAAAAAAAAAAAAA",
    ])

    /// 城樓：瓦頂、兩扇窗、下面一個拱門
    static let gatehouse = PixelSprite([
        "........kk........",
        ".......keEk.......",
        ".....kkeeEEkk.....",
        "...kkeeeeEEEEkk...",
        ".kkeeeeeeEEEEEEkk.",
        "kkkkkkkkkkkkkkkkkk",
        "..kaaaaaaaaaaAAk..",
        "..kaaknaaaaknAAk..",
        "..kaaknaaaaknAAk..",
        "..kaaaaaaaaaaAAk..",
        "kkkkkkkkkkkkkkkkkk",
        "kaAkaAkaAkaAkaAkAk",
        ".kaaaaaaaaaaaaAAk.",
        ".kaaaaakkkkaaaAAk.",
        ".kaaaaknnnnkaaAAk.",
        ".kaAaknnnnnnkaAAk.",
        ".kaaaknBnnBnkaAAk.",
        ".kaaaknBnnBnkAAAk.",
        ".kaAaknBnnBnkaAAk.",
        ".kaaaknBnnBnkaAAk.",
        ".kaaaknBnnBnkaAAk.",
    ])

    /// 尖塔帶旗
    static let spire = PixelSprite([
        "...kkkk.",
        "...kRRRk",
        "...kRRk.",
        "...kkk..",
        "...k....",
        "..kkk...",
        "..kek...",
        ".keeEk..",
        ".keeEk..",
        "keeeEEk.",
        "keeeEEk.",
        "kkkkkkk.",
        ".kaaAk..",
        ".kanAk..",
        ".kanAk..",
        ".kaaAk..",
        ".kaaAk..",
        ".kaaAk..",
        ".kanAk..",
        ".kanAk..",
        ".kaaAk..",
        ".kaaAk..",
        ".kaaAk..",
        ".kaaAk..",
    ])

    /// 柏樹：又瘦又高
    static let cypress = PixelSprite([
        "..kk..",
        ".klLk.",
        ".klLk.",
        "kllLLk",
        "klLLLk",
        "kllLLk",
        "klLLLk",
        "klLLLk",
        "kllLLk",
        "klLLLk",
        "klLLLk",
        "kLLLLk",
        ".kLLk.",
        ".kbBk.",
        ".kbBk.",
        ".kbBk.",
    ])

    /// 噴泉，兩拍輪流：水從上面的小盆落到下面的大池
    static let fountain = PixelSprite([
        ".......ww.......",
        "......wqqw......",
        ".....q.kk.q.....",
        "....q.kaAk.q....",
        ".....kaqqAk.....",
        "......kaAk......",
        "...q..kaAk..q...",
        ".kkkkkkaAkkkkkk.",
        "kaqqqwqqqqwqqqAk",
        "kaaQqqQqqqQqqAAk",
        ".kaaaaaaaaaAAAk.",
        "..kkkkkkkkkkkk..",
    ])

    static let fountainAlt = PixelSprite([
        "......w..w......",
        ".....wqwwqw.....",
        "....q..kk..q....",
        "...q..kaAk..q...",
        ".....kaqqAk.....",
        "..q...kaAk...q..",
        "......kaAk......",
        ".kkkkkkaAkkkkkk.",
        "kaqwqqqqwqqqqwAk",
        "kaaqQqqqQqqQqAAk",
        ".kaaaaaaaaaAAAk.",
        "..kkkkkkkkkkkk..",
    ])

    static let cityThings = [rampart, gatehouse, spire, cypress, fountain, fountainAlt]
}
