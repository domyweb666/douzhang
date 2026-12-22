/// 無名之神（自訂的標籤）：小屋 → 長屋 → 石屋 → 瓦房 → 塔樓。T、t 是那條線的標籤色。
enum PixelArtNameless {
    /// 小屋：一層一層的茅草頂，門簾是標籤色
    static let hut = PixelSprite([
        ".......kk.......",
        "......kyyk......",
        ".....kyyYyk.....",
        "....kyyyyYYk....",
        "...kyyYyyyyYk...",
        "..kyyyyyYyyYYk..",
        ".kyYyyyyyyYyyYk.",
        "kYYYYYYYYYYYYYYk",
        "..kbbkTTTtkbBk..",
        "..kbbkTTttkbBk..",
        "..kbBkTtTtkbBk..",
        "..kkkkkkkkkkkk..",
    ])

    /// 長屋：長長一條標籤色屋頂，木板牆，兩扇亮著的窗一個門
    static let longhouse = PixelSprite([
        ".kk............kk.",
        "..kkkkkkkkkkkkkk..",
        ".kTTTtTTTTtTTTTtk.",
        "kTTtTTTTtTTTTtTTtk",
        "kttttttttttttttttk",
        ".kbbbbbbbbbbbbbBk.",
        ".kbffbBbnnbBbffBk.",
        ".kbfobbbnnbbbfoBk.",
        ".kbbbbBbnnbBbbbBk.",
        ".kBBBBBBnnBBBBBBk.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 石屋：石頭牆、標籤色屋頂、冒煙的煙囪、一扇亮著的窗
    static let stonehouse = PixelSprite([
        "............g...",
        "...........kkk..",
        ".......kk..kGk..",
        ".....kkTTkkkGk..",
        "...kkTTTTTtkGk..",
        ".kkTTtTTTTTTtkk.",
        "kttttttttttttttk",
        ".kkkkkkkkkkkkkk.",
        ".kaggGgggGgggGk.",
        ".kagkkkGkkkkgGk.",
        ".kgGkfkgknnkGGk.",
        ".kagkkkgknnkgGk.",
        ".kggGggGkndkGGk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 瓦房：兩層樓，一排一排的瓦頂；窗邊是標籤色的窗板與花台，門口一道標籤色的雨遮
    static let tilehouse = PixelSprite([
        "...........kkk....",
        "...kkkkkkkkkEkk...",
        "..keeEeeEeeEeeEk..",
        ".kEeeEeeEeeEeeEek.",
        "keEeeEeeEeeEeeEeEk",
        "kkkkkkkkkkkkkkkkkk",
        "..kaccccccccccAk..",
        "..kackkkcckkkcAk..",
        "..kacTfTccTfTcAk..",
        "..kacTfTccTfTcAk..",
        "..kaclrlcclrlcAk..",
        ".kTTtTTtTTtTTtTTk.",
        "kttttttttttttttttk",
        "..kaccckkkkcccAk..",
        "..kaccckbBkcccAk..",
        "..kaccckbdkcccAk..",
        "..kaccckbBkcccAk..",
        "..kkkkkkkkkkkkkk..",
    ])

    /// 塔樓：有垛口的石塔，頂上一面標籤色的旗、腰上掛一條布；旁邊接一間瓦頂的小屋
    static let tower = PixelSprite([
        "......kTT.........",
        "......kTTt........",
        "......kt..........",
        "kkk..kkk..kkk.....",
        "kak..kgk..kGk.....",
        "kakkkkgkkkkGk.....",
        "kaagggggggGGk.....",
        "kagggkkkgggGk.....",
        "kagGgkfkggGGk.....",
        "kagggkfkgggGk.....",
        "kaggTTTTTgGGkkk...",
        "kagGtTtTtggGkeekk.",
        "kagggkkkggGGkeEeEk",
        "kaggGkfkgggGkkkkkk",
        "kagggkfkggGGkcccAk",
        "kagGgggggggGkcfcAk",
        "kaggkkkkkgGGkcccAk",
        "kagGknnnkggGkccAAk",
        "kaggknnnkgGGkcccAk",
        "kkkkkkkkkkkkkkkkkk",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [hut, longhouse, stonehouse, tilehouse, tower]
}
