/// 湊出來的東西（寬 16、高 12 格以內）：拿得動的、擺得下的。會動的與蓋起來的在 PixelArtMixesMore.swift，
/// 木刻小像、鼓、骨片、小雞、籃子、頭帶、坐石的圖在 PixelArtKeeps.swift。
enum PixelArtMixes {
    /// 焦掉的果醬：一半還紅的在往外流，一半燒成黑的，木匙插在裡面
    static let jam = PixelSprite([
        "..........kkk.",
        "..A..A...kbbk.",
        ".A..A...kbBk..",
        "..A..A..kbBk..",
        ".kkkkkkkbBkkk.",
        "kPrrwrrrBRnnnk",
        "krrrrrrRrRnnnk",
        "kkrkkrrkRkknkk",
        ".kGkgkrkGkkkk.",
        ".kGgggkGGGnnk.",
        "..kGGGGGGnnk..",
        "...kkkkkkkk...",
    ])

    /// 石輪：圓石頭中間鑿了洞，穿一根木軸
    static let wheel = PixelSprite([
        "....kkkk....",
        "..kkggggkk..",
        ".kgggggggGk.",
        ".kgggkkggGk.",
        "kgggkBBkggGk",
        "kggkBbbBkgGk",
        "kggkBbbBkgGk",
        "kgggkBBkgGGk",
        ".kgggkkgGGk.",
        ".kggggGGGGk.",
        "..kkGGGGkk..",
        "....kkkk....",
    ])

    /// 補好的小船：一根桅杆、一面小帆
    static let boat = PixelSprite([
        "........k.......",
        ".......kak......",
        ".......kaak.....",
        ".......kaaak....",
        ".......kaaaak...",
        ".......kkkkkk...",
        ".......kb.......",
        "kkkkkkkkbkkkkkkk",
        "kbbbbbbbbbbbbbBk",
        ".kBBBBBBBBBBBBk.",
        "..kkkkkkkkkkkk..",
    ])

    /// 魚燈：提把下面一罐水，夜光魚在裡面游
    static let lantern = PixelSprite([
        "...kkkk...",
        "..k....k..",
        "..kkkkkk..",
        ".kwuuuuuk.",
        ".kuuffuuk.",
        ".kufuuffk.",
        ".kuuffuUk.",
        ".kufuuuUk.",
        ".kuUUUUUk.",
        "..kkkkkk..",
    ])

    /// 旅人的地圖：攤開的皮，一條河、一棵樹、三個紅點
    static let roadMap = PixelSprite([
        ".kkkkkkkkkkkkkk.",
        "kwccccccccccccSk",
        ".kcrcccccllccSk.",
        ".kccBccclLLlrSk.",
        ".kcccBcccBBBcSk.",
        ".kUccccBccBccSk.",
        ".kuUcccBcBcccSk.",
        ".kcuUcccrccccSk.",
        ".kccuUuccccccSk.",
        "kwSSSSuUSSSSSSSk",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 三拍子的木樁：一二三越來越高，三條腿的蛙蹲在最高那根
    static let stumps = PixelSprite([
        ".........kk.kk..",
        "........kwlkwlk.",
        "........klllllk.",
        ".......klkkkkllk",
        ".......kLllllLLk",
        ".......kkkkkkkkk",
        "......kkkkkcccck",
        ".....kcccckrrrRk",
        ".kkkkkuuuUkbbbBk",
        "kcccckbbbBkrrrRk",
        "kfffYkuuuUkrrrRk",
        "kkkkkkkkkkkkkkkk",
    ])

    /// 藍色的筆：白羽毛沾了藍，底下是剛畫的第一筆
    static let bluePen = PixelSprite([
        "...........kkkk.",
        ".........kkwwwk.",
        "........kwwwwAk.",
        ".......kwwAwAk..",
        "......kwwAwAk...",
        ".....kwwAwAkk...",
        ".....kuAwAk.....",
        "....kuUAkk......",
        "....kUkk........",
        "...kUk..........",
        "UU.kk.UU..UUU..U",
        "..UUUU..UU...UU.",
    ])

    /// 太陽石：會發亮的橘黃石頭（星象那棟是灰石碑）
    static let glowStone = PixelSprite([
        "..f...kkkk...f..",
        "...f.kwffok.f...",
        "....kwffffok....",
        "...kwwfffoook...",
        "ff.kwffffoook.ff",
        "...kffffooomk...",
        "...kfffooommk...",
        ".f.kffooommmk.f.",
        "f...kfooommk...f",
        ".kkkkkoommkkkkk.",
        "kaggGkkkkkkagGGk",
        "kkkkkkkkkkkkkkkk",
    ])

    /// 會轉的太陽：發亮的石頭裝在輪子裡，八道光（星象那棟是金圈）
    static let sunWheel = PixelSprite([
        "......kk......",
        ".kk..kffk..kk.",
        "kffkkkffkkkffk",
        ".kfkgggggGkfk.",
        "..kggkffkgGk..",
        "kkgggfwffgGGkk",
        "kfkkkffffkkkfk",
        "kkgggfffogGGkk",
        "..kggkookgGk..",
        ".kfkgggGGGkfk.",
        "kffkkkbBkkkffk",
        ".kk.kbbBBk.kk.",
    ])

    /// 門後的口訣：一根繩掛五串，結的顏色與位置都不一樣
    static let knotRope = PixelSprite([
        "kkk..........kkk",
        "kBbkkkkkkkkkkbBk",
        ".kBbbbbbbbbbbBk.",
        "kkkkkkkkkkkkkkkk",
        "kyYkyYkyYkyYkyYk",
        "krRkyYkuUkyYkrRk",
        "kyYkuUkyYkrRkyYk",
        "kyYkyYkuUkyYkyYk",
        "krRkyYkyYkrRkuUk",
        "kyYkuUkkkkyYkyYk",
        "kkkkyYk..kyYkkkk",
        "...kkkk..kkkk...",
    ])

    /// 紅花田：一整片紅花（土地那塊是綠的菜苗）
    static let redField = PixelSprite([
        "...k.....k......",
        "..krk.k.krk..k..",
        ".krfrkrkrfrkkrk.",
        "..krkrfrkrkkrfrk",
        ".kLrLkrkLLkLkrk.",
        "krkLkrkLkrkLkLk.",
        "rfrkkrfrkrfrkkrk",
        "krkLLkrkLkrkLrfr",
        "kLlLlLLlLLlLLkrk",
        "klLllLllLlLllLLk",
        ".kBnBBBnBBBnBBk.",
        "..kkkkkkkkkkkk..",
    ])
}
