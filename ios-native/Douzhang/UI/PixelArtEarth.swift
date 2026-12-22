/// 大地之神（一般）：農田 → 水井 → 倉庫 → 水車磨坊 → 市集。T、t 是那條線的標籤色。
enum PixelArtEarth {
    /// 農田：兩壟剛冒芽的田，田邊站一個穿標籤色衣服的稻草人
    static let field = PixelSprite([
        "...........kkk..",
        "..........kyyyk.",
        ".........kyYYYyk",
        "..........kccck.",
        ".........bTTTTTb",
        ".l...l...l.TtT..",
        "lLl.lLl.lLl.b...",
        "kkkkkkkkkkkkkkkk",
        "kbbbbbbbbbbbbbBk",
        "kBBlBBBlBBBlBBBk",
        "kblLlblLlblLlbBk",
        "kbbbbbbbbbbbbbBk",
        "kkkkkkkkkkkkkkkk",
    ])

    /// 水井：石頭砌的井、標籤色的小屋頂、轆轤上吊著一桶水
    static let well = PixelSprite([
        "....kkkkkkkk....",
        "...kTTTTTTTtk...",
        "..kTTtTTTtTTtk..",
        ".kttttttttttttk.",
        "..kbkBBBBBBkBk..",
        "..kbk..y...kBk..",
        "..kbk.bqB..kBk..",
        "..kbk.bBB..kBk..",
        ".kkkkkkkkkkkkkk.",
        ".kagggGgggGggGk.",
        ".kgGgggGgggGgGk.",
        ".kagGgggGgggGGk.",
        ".kgggGgggGggGGk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 倉庫：泥牆的穀倉，標籤色的折線屋頂上開一個閣樓口，門邊堆著穀子
    static let barn = PixelSprite([
        ".....kkkkkk.....",
        "...kkTTTTTtkk...",
        "..kTTTtTTTTTtk..",
        ".kTTTTTnnTTtTtk.",
        ".kTTtTTnnTTTTtk.",
        "kttttttttttttttk",
        ".kacckkkkkkccAk.",
        ".kacckbBbBkccAk.",
        ".kacckbBbBkccAk.",
        ".kacckbBdBkccAk.",
        ".kacckbBbBkcyAk.",
        ".kacckbBbBkyyYk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 水車磨坊：標籤色屋頂的磨坊，側邊一座大木水車泡在水裡
    static let mill = PixelSprite([
        "..........kkk.....",
        ".........kTTtk....",
        "........kTTTTtk...",
        ".......kTTtTTTtk..",
        "......kTTTTTtTTtk.",
        ".....kTTtTTTTTtTtk",
        ".....ktttttttttttk",
        "...kkkkccccccccAk.",
        ".kkbbbbkkccckkkAk.",
        ".kbnbbnbkccckfkAk.",
        "kbnnbbnnbkcckkkAk.",
        "kbbbiIbbbkcccccAk.",
        "kbbbIIbbBkckkkkAk.",
        "kbnnbBnnBkcknnkAk.",
        ".kbnbBnBkccknnkAk.",
        ".kkbBBBkkccknnkAk.",
        "QqqQqqaQqqkkkkkkk.",
    ])

    /// 市集：兩層的市場，標籤色條紋的布棚，攤上擺滿蔬果，頂上一面旗
    static let market = PixelSprite([
        "........dd........",
        "........kTT.......",
        "........kTt.......",
        "......kkkkkk......",
        "....kkaaTTaakk....",
        "...kTTaaTTaaTTk...",
        "..kAttAAttAAttAk..",
        "...kbnnnndnnnBk...",
        "...kbnnnnnnnnBk...",
        ".kkkkkkkkkkkkkkkk.",
        "kTTaaTTaaTTaaTTaak",
        "kTTaaTTaaTTaaTTaak",
        "kttAAttAAttAAttAAk",
        ".kbnnnnnnnnnnnnBk.",
        ".kbnnnnnnnnnnnnBk.",
        ".kbrrorlLllyoyyBk.",
        ".kbbbbBbbbBbbbBBk.",
        ".kbbBbBbBbBbBbBBk.",
        ".kbbbbBbbbBbbbBBk.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [field, well, barn, mill, market]
}
