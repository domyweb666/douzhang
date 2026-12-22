/// 鍛造之神（工作）：石斧 → 窯 → 工坊 → 鐵匠鋪 → 大熔爐。T、t 是那條線的標籤色。
enum PixelArtForge {
    /// 石斧：劈在樹樁上，斧頭用標籤色的繩子綁在柄上
    static let axe = PixelSprite([
        "..kk......kk....",
        ".kagk....kbBk...",
        "kaggGkkkkTTtk...",
        "kgggggggGTTtk...",
        "kggggGGGGTttk...",
        "kgGGkkkkkTttk...",
        ".kGGk....kbBk...",
        "..kk.....kbBk...",
        ".........kbBk...",
        ".........kbBk...",
        "...kkkkkkkbBkk..",
        "..kcccbcckbBcck.",
        "..kbbbbbbbbbbBk.",
        "..kbBbbBbbBbBBk.",
        ".lkbBbbBbbBbBBkL",
    ])

    /// 窯：泥土圓頂，裡面燒著火，腰上一圈標籤色，頂上冒煙
    static let kiln = PixelSprite([
        ".........gg.....",
        ".......gg.......",
        ".....kkkkkk.....",
        "...kkaaccccAkk..",
        "..kaacccAcccAAk.",
        "..kTTTTTTTTTTtk.",
        ".kacckkkkkkccAk.",
        ".kackrofforkcAk.",
        ".kackoffffokcAk.",
        ".kAckrooffrkcAk.",
        ".kackrroorrkAAk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 工坊：標籤色的單斜屋頂、高高冒煙的石煙囪、亮著的窗、門裡有火光
    static let workshop = PixelSprite([
        "...gg...........",
        "..g.............",
        ".kkk............",
        ".kgk............",
        ".kgkkkk.........",
        ".kGkTTTkkkk.....",
        ".kgkTTtTTTTkkkk.",
        ".kGkTTTTTtTTTTTk",
        "kttttttttttttttk",
        ".kbbbbbbbbbbbBk.",
        ".kbkkkbbkkkkbBk.",
        ".kbkfkbbkofkbBk.",
        ".kbkkkbBkrokbBk.",
        ".kbbBbbbkorkbBk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 鐵匠鋪：石牆、標籤色斜頂、高煙囪；敞開的門裡一座鐵砧，旁邊爐火正旺
    static let smithy = PixelSprite([
        ".............g....",
        "............g.g...",
        "............kkkk..",
        "........kk..kgGk..",
        ".......kTtk.kgGk..",
        "......kTTTtkkgGk..",
        ".....kTTtTTtkgGk..",
        "....kTTTTTTTtkGk..",
        "...kTTtTTTTtTtkk..",
        "..kTTTTTtTTTTTtk..",
        ".kttttttttttttttk.",
        "..kagggGggggGgGk..",
        "..kgkkkkkkkkkkGk..",
        "..kgknnnnnnorkGk..",
        "..kGkniiiinfokgk..",
        "..kgknnIInnrokGk..",
        "..kgknIIIInrrkGk..",
        "..kkkkkkkkkkkkkk..",
    ])

    /// 大熔爐：磚砌的高爐頂上噴火、箍著鐵環、掛一面標籤色的旗；旁邊的廠房裡一口青銅坩堝
    static let foundry = PixelSprite([
        "....f.............",
        "...fof............",
        "..rofor...........",
        "..kkkkk...........",
        "..keeEk...........",
        "..kiIIk.......g...",
        "..keeEk......g.g..",
        "..keEEk......kkk..",
        ".kkeeEkk.....kGk..",
        ".keeeeEkkkkkkkGkkk",
        ".keTTeEkTTTTTTTTtk",
        ".keTteEktttttttttk",
        ".keTeeEkgggGggggGk",
        ".kiIIIIkgkkkkkkkgk",
        ".keeeEEkGknnnnnkgk",
        ".kekkkEkgknnmmnkGk",
        ".keofoEkgknfMMnkgk",
        ".kerorEkgknnMMnkgk",
        "kGgGGgGGgGGGgGGgGk",
        "kkkkkkkkkkkkkkkkkk",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [axe, kiln, workshop, smithy, foundry]
}
