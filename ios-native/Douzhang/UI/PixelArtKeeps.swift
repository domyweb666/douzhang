/// 回答提問得到的六樣紀念物，與後來改由湊東西得到的七樣（木刻小像、鼓、骨片、小雞、籃子、頭帶、坐石）。
/// 尺寸跟發現一樣（最寬 16、最高 12 格）。
enum PixelArtKeeps {
    /// 木刻小像：一個小木人，瞇著眼，手抱在肚子上，站在木座上
    static let carving = PixelSprite([
        "...kkkkkk...",
        "..kBBBBBBk..",
        "..kbbbbbBk..",
        "..kbkbbkBk..",
        "..kbbbbbBk..",
        "..kbbnnbBk..",
        "...kbbbBk...",
        "..kkbbbBkk..",
        ".kbkbbbBkBk.",
        ".kbbkkkkbBk.",
        "kkkkbbbBkkkk",
        "kYYYYYYYYYBk",
    ])

    /// 一面鼓：高高的紅色鼓身，獸皮鼓面用黃繩拉緊，繩子在鼓身上交叉
    static let drum = PixelSprite([
        "...kkkkkkkk...",
        ".kkcccccccckk.",
        "kcccwwwccccSSk",
        "kSccccccccSSSk",
        "kkkSSSSSSSSkkk",
        "kyrkkkkkkkkRyk",
        "kryrryyrryrRyk",
        "krryyrryyryRRk",
        "krryyrryyryRRk",
        "kryrryyrryrRyk",
        ".kkrrrrrrRRkk.",
        "...kkkkkkkk...",
    ])

    /// 刻紋骨片：一根骨頭，中間刻了一排痕
    static let bone = PixelSprite([
        ".kk..........kk.",
        "kwwk........kwAk",
        "kwwwkkkkkkkkwwAk",
        ".kwwwkwkwkwkwAk.",
        ".kwawkwkwkwkaAk.",
        "kwaakkkkkkkkaaAk",
        "kaAk........kaAk",
        ".kk..........kk.",
    ])

    /// 小雞：圓滾滾、嘴朝右
    static let chick = PixelSprite([
        "...kkkk...",
        "..kfffyk..",
        ".kffffyyk.",
        ".kfffkfykk",
        ".kffffyyok",
        "kfffffyykk",
        "kfyyffyyk.",
        "kffyyyyYk.",
        ".kfyyyYk..",
        "..kkkkk...",
        "..ko.ko...",
    ])

    /// 森林鳥的羽毛：小、斜放、棕色，尖端深色帶一道白，下面露出一截羽管（山上那根是直的、白的）
    static let feather = PixelSprite([
        "..........kkkk.",
        "........kknnnnk",
        "......kkwnnncnk",
        "....kkbbwnnck..",
        "...kbbbbbwcwk..",
        "..kbkbbbccBBk..",
        "..kbbbccBBkk...",
        "..kbccBBBk.....",
        ".kkcBBkkk......",
        ".kckkk.........",
        "kck............",
        "kk.............",
    ])

    /// 籃子：編好的空籃，兩邊有耳朵、沒有提把（野莓那只有提把）
    static let basket = PixelSprite([
        "...kkkkkkkk...",
        ".kkyyyyyyyykk.",
        "kykBnnnnnnBkYk",
        "ykkkyyyyyykkkY",
        "kykyyyyyyyYkYk",
        ".kkYkyYkyYkkk.",
        ".kykyYkyYkyYk.",
        ".kYkyYkyYkyYk.",
        ".kykyYkyYkyYk.",
        "..kYYYYYYYYk..",
        "...kkkkkkkk...",
    ])

    /// 跑贏的頭帶：一圈紅布，右邊打結垂兩條
    static let headband = PixelSprite([
        "...kkkkkkkk.....",
        ".kkRRRRRRRRkk...",
        "kRRkkkkkkkkRRk..",
        "krk........kRkk.",
        "krrkkkkkkkkrRRRk",
        "krrrrdffdrrrkRkk",
        ".krrrdffdrrRkrRk",
        "..kkkkkkkkkkrRrk",
        "...........krkRk",
        "............k.k.",
    ])

    /// 老人的手杖：頂端彎一個鉤，纏一圈布
    static let cane = PixelSprite([
        "..kkkk..",
        ".kbbbBk.",
        "kbBkkbBk",
        "kbk.kbBk",
        ".k..kbBk",
        "....kbBk",
        "....kuUk",
        "....kUUk",
        "....kbBk",
        "....kbBk",
        "....kbBk",
        ".....kk.",
    ])

    /// 坐石：一片平石架在兩塊石頭上，長了點草
    static let seat = PixelSprite([
        "..kkkkkkkkkkkk..",
        ".kaaaaaaaaaggGk.",
        "kaagggggggggGGGk",
        "kGGGGGGGGGGGGGGk",
        ".kkkkkkkkkkkkkk.",
        "..kggGk..kggGk..",
        "..kgGGk..kgGGk..",
        "l.kGGGk.lkGGGk.l",
        "LlkkkkkLlkkkkkLl",
    ])

    /// 河紋旗：橫掛的藍旗，兩道白浪
    static let riverFlag = PixelSprite([
        ".kk...........",
        "kddk..........",
        "kbBkkkkkkkkkk.",
        "kbBuuuuuuuuUUk",
        "kbBuwwuuwwuuUk",
        "kbBwuuwwuuwwUk",
        "kbBuuuuuuuuUk.",
        "kbBuwwuuwwuuUk",
        "kbBwuuwwuuwwUk",
        "kbBUUUUUUUUUUk",
        "kbBkkkkkkkkkk.",
        "kkkk..........",
    ])

    /// 山紋旗：直掛的長旗，一座白頂的山，下緣剪成兩個尖
    static let mountainFlag = PixelSprite([
        "kkkkkkkkkkkk",
        "kbbbbbbbbbBk",
        "kkkkkkkkkkkk",
        ".kffffffffk.",
        ".kfffkkfffk.",
        ".kffkwwkffk.",
        ".kfkwwwukfk.",
        ".kkggaggGkk.",
        ".kgagggGGGk.",
        ".kkkkkkkkkk.",
        ".krrk..krRk.",
        ".kkk....kkk.",
    ])

    /// 石刀：磨尖的灰石片，下面纏皮繩的短木柄（房子那把石斧是橫的斧頭劈在樹樁上）
    static let blade = PixelSprite([
        ".........kkk",
        "........kaGk",
        ".......kaaGk",
        "......kaagGk",
        ".....kaaggGk",
        "....kaaggGk.",
        "...kaaggGk..",
        "..kcaggGk...",
        ".kbckGGk....",
        "kbbbckk.....",
        "kbBBk.......",
        ".kkk........",
    ])

    /// 水罐：細脖子、一邊有把手的藍灰罐子，罐口看得到水（陶罐是紅的、沒有把手）
    static let jar = PixelSprite([
        "..kkkkkk....",
        ".kqwqqqQk...",
        "..kiiiIkkk..",
        "...kiIk..kk.",
        "..kiiiIk..k.",
        ".kiiiiiIk.k.",
        "kiwiiiiiIkk.",
        "kiwiiiiiIk..",
        "kuUuUuUuUk..",
        "kiiiiiiIIk..",
        ".kiiiiIIk...",
        "..kkkkkk....",
    ])

    static let all: [PixelSprite] = [
        blade, jar, carving, drum, bone, chick, feather, basket, headband, cane, seat,
        riverFlag, mountainFlag,
    ]
}
