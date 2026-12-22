/// 小東西：50 份就蓋得起、可以蓋很多個。石堆與麥田沿用場景小物（PixelArtScenery.rock、wheat），
/// 這裡是另外四樣，加上崇拜時往上飄的光點。最高 12 格（地塊上排得下）。
enum PixelArtSmalls {
    /// 圖騰（智慧之神）：木柱上兩張臉，頂、翅膀、腰帶是標籤色。
    /// 不用大旗 standard：那是寫死的紅旗，跟青銅時代的佈景撞
    static let totem = PixelSprite([
        "..kkkkkkkk..",
        "..kTTTTttk..",
        "..kbbbbbBk..",
        "kkkbkbbkBkkk",
        "TTkbbwwbBkTt",
        "tTkbbbbbBkTt",
        "kkkTTTTttkkk",
        "..kbbbbbBk..",
        "..kbkbbkBk..",
        "..kbbnnbBk..",
        "..kttttttk..",
        ".kGgggggGGk.",
    ])

    /// 柴堆（星辰之神）：三層木頭堆成小山，看得到一圈一圈的切面
    static let woodpile = PixelSprite([
        "....kkkkk....",
        "....kyYbk....",
        "....kbbBk....",
        "..kkBBBBBkk..",
        "..kyYbByYbk..",
        "..kbbBBbbBk..",
        "kkBBBBBBBBBkk",
        "kyYbByYbByYbk",
        "kbbBBbbBBbbBk",
        "kkkkkkkkkkkkk",
    ])

    /// 皮帳（力量之神）：尖頂的獸皮帳篷，木棍從頂上交叉伸出來，門簾是標籤色。
    /// 不用小屋 hut：那是無名之神的第一棟，兩個長一樣會分不出來
    static let tent = PixelSprite([
        "....B....B....",
        ".....B..B.....",
        "......kk......",
        ".....kcSk.....",
        "....kccSSk....",
        "...kccTtSSk...",
        "..kcScTtSSSk..",
        ".kcccTTttSSSk.",
        "kccScTnntSSSSk",
    ])

    /// 陶罐（無名之神）：寬肚子的陶罐，腰上一圈標籤色的花紋
    static let pot = PixelSprite([
        "..kkkkkk..",
        ".kennnnEk.",
        "..kkeEkk..",
        ".kkeeeEkk.",
        "keceeeeEEk",
        "kTTTTTTTTk",
        "ktTtTtTtTk",
        "keeeeeeEEk",
        ".keeeeEEk.",
        "..kkkkkk..",
    ])

    /// 崇拜時那塊地上方往上飄的光點
    static let spark = PixelSprite([
        ".f.",
        "fwf",
        ".d.",
    ])

    static let all = [totem, woodpile, tent, pot, spark]
}
