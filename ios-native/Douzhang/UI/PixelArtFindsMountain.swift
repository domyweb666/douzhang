/// 山上帶回來的八樣，all 照編號排。每樣最寬 16、最高 12 格；外緣一圈墨色，光從左上來，右邊與下面暗。
enum PixelArtFindsMountain {
    /// 圓得過頭的石頭：正圓，沒有縫，左上一塊亮
    static let roundStone = PixelSprite([
        "....kkkk....",
        "..kkggggkk..",
        ".kgaaggggGk.",
        ".kaaagggggk.",
        "kgaagggggGGk",
        "kgggggggggGk",
        "kggggggggGGk",
        "kgggggggGGGk",
        ".kgggggGGGk.",
        ".kGgGgGGGGk.",
        "..kkGGGGkk..",
        "....kkkk....",
    ])

    /// 一根大羽毛：直立，白羽黑尖，金色的羽軸
    static let plume = PixelSprite([
        "......kkk.",
        "....kkknnk",
        "...kwknnnk",
        "..kwwwknnk",
        ".kwwwywnk.",
        ".kwwywwAk.",
        "kwwwywAk..",
        "kwwywwAAk.",
        ".kwywAAk..",
        "..kyAkk...",
        "..kyk.....",
        "..kk......",
    ])

    /// 牆上的手印：石片上一隻紅手印
    static let handprint = PixelSprite([
        "..kkkkkkkkkkk.",
        ".kaaaaggggggGk",
        "kaagRgRgRgggGk",
        "kaggRgRgRgRgGk",
        "kaggRgRgRgRgGk",
        "kagggRRRRRRgGk",
        "kgRRgRRRRRRgGk",
        "kggRRRRRRRggGk",
        "kgggRRRRRRgGGk",
        "kggggRRRRggGk.",
        ".kGGGGGGGGGGk.",
        "..kkkkkkkkkk..",
    ])

    /// 會唱歌的洞：黑黑的洞口飄出兩個音符
    static let singingCave = PixelSprite([
        "............ppp.",
        "...kkkkk....p.p.",
        "..kaggggk...p...",
        ".kaggggGGk.pp...",
        ".kggkkkGGk.pp...",
        "kagknnnkGGk.....",
        "kgknnnnnkGk..ppp",
        "kgknnnnnkGk..p.p",
        "kgknnnnnkGGk.p..",
        "kGknnnnnkGGkpp..",
        "kGknnnnnkGGkpp..",
        "kkkkkkkkkkkk....",
    ])

    /// 藍色的石頭：剖成兩半，灰殼裡面是藍的
    static let blueStone = PixelSprite([
        "...kkkk.........",
        "..kggggkk...kk..",
        ".kgaggggGk.kGGk.",
        "kgagggkkkkkGUUGk",
        "kgaggkuuUkkUuuUk",
        "kggggkuwuUkuwuUk",
        "kggggkuuuUkuuuUk",
        "kgggGkuuUUkuuUUk",
        ".kgGGGkUUkkGUUGk",
        "..kGGGGkk..kGGk.",
        "...kkkkk....kk..",
    ])

    /// 冰裡的花：透明的冰塊，裡面一朵紅花
    static let iceFlower = PixelSprite([
        "..kkkkkkkkkk",
        ".kwwwwwwwqQk",
        "kwwwwwwwqkQk",
        "kkkkkkkkkqQk",
        "kwqqrrqqkqQk",
        "kwqrrrrqkqQk",
        "kqqrffrqkqQk",
        "kqqrrrrqkqQk",
        "kqqqrLqqkQk.",
        "kqqLLLqqkk..",
        "kqqqqLqQk...",
        "kkkkkkkkk...",
    ])

    /// 山頂的雪：灰罐口上圓圓一大球雪
    static let snow = PixelSprite([
        ".....kkkk.....",
        "...kkwwwwkk...",
        "..kwwwwwwwuk..",
        ".kwwwwwwwwuuk.",
        ".kwwwwwwwwuuk.",
        "kkwwkwwwukuukk",
        "kGkwkkwukgkkGk",
        ".kgkgakkggGGk.",
        ".kgaggggggGGk.",
        ".kgagggggGGGk.",
        "..kgggggGGGk..",
        "...kkkkkkkk...",
    ])

    /// 溫泉水：矮寬的罐子，熱水冒著煙
    static let hotSpring = PixelSprite([
        "...w....w.....",
        "..ww...ww..w..",
        "..w....w..ww..",
        "...w....w.w...",
        "...ww...ww.w..",
        "..kkkkkkkkkk..",
        ".kqqwqqqqwqQk.",
        "kPkkkkkkkkkkPk",
        "kpppppppppPPPk",
        ".kpwppwppwPPk.",
        "..kppppppPPk..",
        "...kkkkkkkk...",
    ])

    static let all: [PixelSprite] = [
        roundStone, handprint, blueStone, snow, plume, singingCave, iceFlower, hotSpring,
    ]
}
