/// 力量之神（運動）：狩獵場 → 馬廄 → 競技場。T、t 是那條線的標籤色。
enum PixelArtStrength {
    /// 狩獵場：木架上一面箭靶，圈是標籤色
    static let range = PixelSprite([
        "......cccc......",
        "....ccTTTTcc....",
        "...cTTccccTTc...",
        "...cTccTTccTc...",
        "..cTTcTrrTcTTc..",
        "..cTTcTrrTcTTc..",
        "...cTccTTccTc...",
        "...cTTccccTTc...",
        "....ccTTTTcc....",
        "......cccc......",
        "......b..b......",
        ".....bb..bb.....",
        "....bb....bb....",
        "...bb......bb...",
    ])

    /// 馬廄：標籤色屋頂，半截門上探出一匹馬，旁邊一堆乾草
    static let stable = PixelSprite([
        "..TTTTTTTTTTTT..",
        ".TTTTTTTTTTTTTT.",
        "tttttttttttttttt",
        ".bbbbbbbbbbbbbb.",
        ".bnnnnnnnbbbbbb.",
        ".bnnBBnnnbbyybb.",
        ".bnBBBBknbyyyyb.",
        ".bnBBwBBnbyyyyb.",
        ".bnnBBBnnbbbbbb.",
        ".bBBBBBBBbbbbbb.",
        ".bBbBbBbBbbbbbb.",
        ".bBBBBBBBbbbbbb.",
        ".BBBBBBBBBBBBBB.",
    ])

    /// 競技場：兩層拱門的圓形看台，兩邊插著標籤色的旗
    static let arena = PixelSprite([
        "..TT.........TT.",
        "..TT.........TT.",
        "..k..........k..",
        "..k.cccccccc.k..",
        ".cccccccccccccc.",
        "cccccccccccccccc",
        "cnncnncnncnncnnc",
        "cnncnncnncnncnnc",
        "cccccccccccccccc",
        "gggggggggggggggg",
        "cnncnncnncnncnnc",
        "cnncnncnncnncnnc",
        "cnncnncnncnncnnc",
        "GGGGGGGGGGGGGGGG",
    ])
}

/// 大地之神（一般）：農田 → 水井 → 倉庫。
enum PixelArtEarth {
    /// 農田：兩壟剛冒芽的田，田邊插一面標籤色的小旗
    static let field = PixelSprite([
        "............TT..",
        "............TTT.",
        "............b...",
        ".l...l...l..b...",
        "lLl.lLl.lLl.b.l.",
        "BBBBBBBBBBBBBBBB",
        "bbbbbbbbbbbbbbbb",
        ".l...l...l...l..",
        "lLl.lLl.lLl.lLl.",
        "BBBBBBBBBBBBBBBB",
        "bbbbbbbbbbbbbbbb",
    ])

    /// 水井：石頭砌的井、標籤色的小屋頂、吊著一個水桶
    static let well = PixelSprite([
        "....TTTTTTTT....",
        "...TTTTTTTTTT...",
        "..tttttttttttt..",
        "...b........b...",
        "...b....k...b...",
        "...b....k...b...",
        "...b...BBB..b...",
        "...b...BBB..b...",
        "..GGGGGGGGGGGG..",
        "..gggGgggGgggG..",
        "..gGgggGgggGgg..",
        "..gggGgggGgggG..",
        "..gGgggGgggGgg..",
        "..GGGGGGGGGGGG..",
    ])

    /// 倉庫：高高的穀倉，標籤色屋頂，門邊堆著穀子
    static let barn = PixelSprite([
        "......TTTT......",
        "....TTTTTTTT....",
        "..TTTTTTTTTTTT..",
        ".TTTTTTTTTTTTTT.",
        "tttttttttttttttt",
        ".cccccccccccccc.",
        ".cccccBBBBccccc.",
        ".ccccBnnnnBcccc.",
        ".ccccBnnnnBcccc.",
        ".ccccBnnnnBcccc.",
        ".ccccBnnnnBcyyc.",
        ".ccccBnnnnByyyy.",
        ".GGGGGGGGGGGGGG.",
    ])
}

/// 無名之神（自訂的標籤）：小屋 → 長屋 → 石屋。
enum PixelArtNameless {
    /// 小屋：茅草頂，門簾是標籤色
    static let hut = PixelSprite([
        ".......yy.......",
        "......yyyy......",
        ".....yyYyyy.....",
        "....yyyyyYyy....",
        "...yYyyyyyyyy...",
        "..yyyyyYyyyyYy..",
        ".YYYYYYYYYYYYYY.",
        "...bbbTTTTbbb...",
        "...bbbTttTbbb...",
        "...bbbTttTbbb...",
        "...BBBTttTBBB...",
    ])

    /// 長屋：長長一條標籤色屋頂，兩扇窗一個門
    static let longhouse = PixelSprite([
        "..TTTTTTTTTTTT..",
        ".TTTTTTTTTTTTTT.",
        "TTTTTTTTTTTTTTTT",
        "tttttttttttttttt",
        ".bbbbbbbbbbbbbb.",
        ".bwwbbbnnbbbwwb.",
        ".bwwbbbnnbbbwwb.",
        ".bbbbbbnnbbbbbb.",
        ".BBBBBBnnBBBBBB.",
    ])

    /// 石屋：石頭牆、標籤色屋頂、一根煙囪
    static let stonehouse = PixelSprite([
        "..........GG....",
        "..........GG....",
        "......TT..GG....",
        "....TTTTTTGG....",
        "...TTTTTTTTTT...",
        "..TTTTTTTTTTTT..",
        ".tttttttttttttt.",
        "..gggGgggGgggG..",
        "..gGgggGgggGgg..",
        "..ggwwgGnnnggG..",
        "..gGwwggnnnGgg..",
        "..gggGggnnngGg..",
        "..GGGGGGnnnGGG..",
    ])
}
