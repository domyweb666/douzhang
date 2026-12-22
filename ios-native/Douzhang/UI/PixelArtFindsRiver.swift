/// 河邊帶回來的八樣，all 照編號排。每樣最寬 16、最高 12 格；外緣一圈墨色，光從左上來，右邊與下面暗。
/// 甜水的罐子跟山上的兩個、紀念物的水罐，形狀、顏色都錯開，擺在一起才分得出來。
enum PixelArtFindsRiver {
    /// 野莓：提把籃子裝半滿的紅果
    static let berries = PixelSprite([
        "....kkkkkk....",
        "..kkbbbbbBkk..",
        ".kbBkkkkkkbBk.",
        ".kBk......kBk.",
        ".kBk.kkkk.kBk.",
        ".kBkkrrkrkkBk.",
        "kkkrwrRkrwRkkk",
        "kyyyyyyyyyyyYk",
        "kkbyBbyBbyBbkk",
        ".kbBybBybBybk.",
        ".kkByBbyBbykk.",
        "...kkkkkkkk...",
    ])

    /// 三條腿的蛙：側臉朝右，後腿收著
    static let frog = PixelSprite([
        "........kkk...",
        ".......kwwkk..",
        "...kkkkkwkklk.",
        "..kllllllllllk",
        ".klllLlllkkkkk",
        "klllLllllyyyk.",
        "klLLLLklyyyk..",
        "kLLllLLklyk...",
        "kkLLLLkklLk...",
        ".kllkkk.klllk.",
        ".kkkk...kkkkk.",
    ])

    /// 夜光魚：藍色的魚，身上一排亮點
    static let glowfish = PixelSprite([
        ".f....kkkkk.....",
        ".....kUUUUUkk.f.",
        "kk.kkuuuuuuuukk.",
        "kukuufuufuuuwkuk",
        "kuUuuuuuuuuukkuk",
        ".kUufuufuufuuuuk",
        "kUUUuuuuuuuuUkk.",
        "kUkUUfUUfUUUUk..",
        "kk.kkUUUUUUkk...",
        "..f..kkkkkk..f..",
    ])

    /// 沉船的船頭：翹起來的木船頭，下半截泡在水裡
    static let prow = PixelSprite([
        "............kkk.",
        "...........kbbBk",
        "............kbBk",
        "k.k........kbBk.",
        "kbkbkk....kbbBk.",
        "kbbbbbkkkkbbBk..",
        "kBBBBBBBBBBBBk..",
        "kbbbknnkbbbBk...",
        ".kBBknnkBBBk....",
        ".kbbbkkbbbk.....",
        "qqkBBBBBBkqqqwqq",
        "QqqwQQQqqqQQqqQQ",
    ])

    /// 蘆葦笛：斜放的短笛，三個孔，綁一圈紅線
    static let flute = PixelSprite([
        "..........kkk.",
        ".........kyynk",
        "........kyyYk.",
        ".......kynYk..",
        "......kyyYk...",
        ".....kynYk....",
        "....kyyYk.....",
        "...kynYk......",
        "..krrRk.......",
        ".kyyRkrk......",
        "kyyYk.krk.....",
        ".kkk...k......",
    ])

    /// 會夾人的老蟹：左邊那隻大螯舉起來
    static let crab = PixelSprite([
        ".kk..kk.........",
        "krrkkrrk........",
        "krwkkrRk..kk.kk.",
        "krrrrrRk.kwkkwk.",
        ".krrrRk..kkkkkk.",
        "..kRRk.kkrrrrrkk",
        "..krRkkrrwrrrrRk",
        "...krrrrrrrrrrRk",
        "....kkrrrkkkrRRk",
        "..kk.kRRRRRRRRkk",
        ".kRkkRkkkkkkkRRk",
        ".k..kk.kRk.kRkk.",
    ])

    /// 甜水：水從罐口滿出來，沿兩邊流到地上
    static let water = PixelSprite([
        ".....qqqq.....",
        "...kqwwqqQk...",
        "..qkkkkkkkkQ..",
        "..qkeeeeeEkQ..",
        ".wq.kceeEk.Qq.",
        ".q.kceeeeEk.Q.",
        ".qkceeeeeEEkQ.",
        "qqkceeeeeEEkQq",
        "qwkeeeeeeEEkQw",
        "qqwkeeeeEEkqQq",
        ".qqqkkkkkkqQQ.",
        "..QQQqqqqQQ...",
    ])

    /// 小鯰魚：灰色扁頭、白肚子，嘴邊三根長鬚，一根往前翹、兩根往下垂
    static let catfish = PixelSprite([
        "......kk........",
        ".....kIIk......k",
        "kk..kkiikkkkk.k.",
        "kIkkiiiiiiiiikk.",
        "kIIiiiiiiiiwkik.",
        ".kIiiiiiiiikkiik",
        "kIIiiiiiiiiiiikk",
        "kIkkaaaaaaaakkk.",
        "kk..kkaaaaakk.k.",
        "......kIIkk.k..k",
        ".......kk..k...k",
        "...........k....",
    ])

    static let all: [PixelSprite] = [
        berries, glowfish, flute, water, frog, prow, crab, catfish,
    ]
}
