/// 一樣場景小物擺在寬的幾成（0 貼左、1 貼右）。
struct PixelProp: Equatable {
    let sprite: PixelSprite
    let share: Double
}

/// 一個時代的佈景：地平線上鋪滿的那一條、遠處的樹與石頭、天上的雲、最前面的村民、右下角那樣東西。
struct PixelDecor: Equatable {
    var tile: PixelSprite?
    var far: [PixelProp]
    var clouds: [Double]
    var villagers: [PixelSprite]
    var corner: PixelSprite
    /// 右下角會動的話，另一拍換這張（營火、鐵砧、噴泉）
    var cornerAlt: PixelSprite?
}

/// 場景小物：樹、石頭、營火、麥田、柵欄、石牆、旗子、太陽、雲。
/// 畫法：外緣一圈墨色或那個材質的深色，光從左上來，右邊與下面暗。
/// 鐵器與城邦的在 PixelArtSceneryMore.swift，各時代擺什麼在 PixelArtDecors.swift。
enum PixelArtScenery {
    static let tree = PixelSprite([
        "....kkkkkk....",
        "..kkllllllkk..",
        ".kllyllllllLk.",
        ".kllllLllllLk.",
        "kllylllllLlLLk",
        "klLlllllllLLLk",
        "kllllLllLlLLLk",
        "klLllllLLLLLLk",
        ".kLLlLLLLLLLk.",
        "..kkLLLLLLkk..",
        "....kkBbkk....",
        ".....kbBk.....",
        ".....kbBk.....",
        ".....kbBk.....",
        "....kbbBBk....",
    ])

    /// 石器時代的枯樹
    static let bareTree = PixelSprite([
        "..B.....B...",
        "..B....B...B",
        "B..B...B..B.",
        ".B.BB.BB.B..",
        "..BBbBBbBB..",
        "...BbbBbB...",
        "....BbbB....",
        "....BbbB....",
        "....BbBB....",
        "....BbbB....",
        "...BBbbBB...",
        "..BB.BB.BB..",
    ])

    /// 石堆：三顆疊在一起，看得到縫
    static let rock = PixelSprite([
        ".....kkkk.....",
        "....kgggGk....",
        "...kgaggGGk...",
        ".kkkggggGGkkk.",
        "kgggkgGGGkgGGk",
        "kgaggkkGkgagGk",
        "kggggGGkggggGk",
        "kggGGGGkgGGGGk",
        "kkkkkkkkkkkkkk",
    ])

    /// 營火，兩拍輪流：石頭圍一圈、兩根柴
    static let campfire = PixelSprite([
        "......f.....",
        ".....ff.....",
        ".....fof....",
        "....foof....",
        "...ofowfo...",
        "..rofwwfor..",
        "..rrofforr..",
        "..kBrrrrBk..",
        ".kbBBBBBBbk.",
        "kgGkgGGkgGGk",
        ".kk.kkkk.kk.",
    ])

    static let campfireAlt = PixelSprite([
        ".....f...o..",
        ".....ff.....",
        "....fof.....",
        "....foof....",
        "...ofwofo...",
        "..rofwwfor..",
        "..rroffrrr..",
        "..kBrrrrBk..",
        ".kbBBBBBBbk.",
        "kgGkgGGkgGGk",
        ".kk.kkkk.kk.",
    ])

    /// 麥田：一排一排的麥穗，下面是葉子與土
    static let wheat = PixelSprite([
        "..y...y...y...y.",
        ".yYy.yYy.yYy.yYy",
        ".yYy.yYy.yYy.yYy",
        "..l.y.l.y.l.y.l.",
        ".ylyYylyYylyYyl.",
        "kYlLYYlLYYlLYYlk",
        "kLlLlLlLlLlLlLlk",
        "kBbBBBbBBBbBBBBk",
        "kkkkkkkkkkkkkkkk",
    ])

    /// 農耕時代的柵欄，沿著地平線一段接一段
    static let fence = PixelSprite([
        ".kk.....",
        "kbBk....",
        "kbBbbbbb",
        "kbBBBBBB",
        "kbBk....",
        "kbBbbbbb",
        "kbBBBBBB",
        "kbBk....",
    ])

    /// 青銅時代的石牆，沿著地平線一段接一段：上面有垛口、下面看得到一塊一塊的石頭
    static let wall = PixelSprite([
        "kkkkk...",
        "kgggk...",
        "kggGkkkk",
        "gagGgggG",
        "gggGgggG",
        "GGGGGGGG",
        "gGgagGgg",
        "gGgggGgg",
        "GGGGGGGG",
    ])

    /// 牆上的小旗：深紅的旗、金色的桿頭
    static let flag = PixelSprite([
        "d.......",
        "kkkkkk..",
        "krrrrRk.",
        "krrrRRRk",
        "krrrRRk.",
        "kkkkkk..",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
        "k.......",
    ])

    /// 青銅時代右下角的大旗：青銅的徽、燕尾、石頭底座
    static let standard = PixelSprite([
        ".d........",
        "dmd.......",
        ".kkkkkkkk.",
        ".krrrrrRk.",
        ".krmmdrRk.",
        ".krmMmrRk.",
        ".krrmrRRk.",
        ".krrrrRRk.",
        ".krRkkrRk.",
        ".kkk..kkk.",
        ".k........",
        ".k........",
        ".k........",
        "kGk.......",
        "kgGk......",
        "kgGGk.....",
    ])

    static let sun = PixelSprite([
        "...oooo...",
        "..offffo..",
        ".offffffo.",
        "offwwfffdo",
        "offwffffdo",
        "offfffffdo",
        "offffffddo",
        ".offffddo.",
        "..oddddo..",
        "...oooo...",
    ])

    static let cloud = PixelSprite([
        ".....wwww.......",
        "...wwwwwwww.ww..",
        "..wwwwwwwwwwwww.",
        ".wwwwwwwwwwwwwwa",
        "wwwwwwwwwwwaaaaa",
        ".aaaaaaaaaaaaaa.",
    ])

    /// 前三個時代的場景小物
    static let basics = [
        tree, bareTree, rock, campfire, campfireAlt, wheat, fence, wall, flag, standard, sun, cloud,
    ]
}
