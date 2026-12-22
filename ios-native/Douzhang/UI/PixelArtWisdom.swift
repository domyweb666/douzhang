/// 智慧之神（閱讀）：壁畫 → 結繩記事 → 文字石板 → 抄書房 → 圖書館。T、t 是那條線的標籤色。
enum PixelArtWisdom {
    /// 壁畫：岩洞口，石壁上用標籤色畫了一頭鹿與一個太陽，洞裡一小堆火
    static let mural = PixelSprite([
        ".....kkkkkk.....",
        "...kkaaggggkk...",
        "..kaaggggggTgk..",
        ".kaTggggggTTTGk.",
        ".kgTTTTggggTgGk.",
        "kaggTgTkkkggggGk",
        "kggggGknnnkgGgGk",
        "kgGgggknnnnkggGk",
        "kggggknnnnnkgGGk",
        "kgGggknnfnnkggGk",
        "kkkkkknrornkkkkk",
    ])

    /// 結繩記事：木架上垂著三條長短不一的繩子，繩結是標籤色
    static let knots = PixelSprite([
        ".kk............kk.",
        "kbBkkkkkkkkkkkkbBk",
        "kbbbbbbbbbbbbbbbBk",
        "kbBBBBBBBBBBBBBBBk",
        "kbBk.yY.yY.yY.kbBk",
        "kbBk.Tt.yY.yY.kbBk",
        "kbBk.yY.Tt.yY.kbBk",
        "kbBk.yY.yY.Tt.kbBk",
        "kbBk.Tt.yY.yY.kbBk",
        "kbBk.yY.Tt.yY.kbBk",
        "kbBk.yY.yY.Tt.kbBk",
        "kbBk.c..yY.yY.kbBk",
        "kbBk....c..yY.kbBk",
        "kbBk.......c..kbBk",
        "kbBkl........lkbBk",
    ])

    /// 文字石板：立著的石板刻了幾行字，頂上一條標籤色，腳邊點一根蠟燭
    static let tablet = PixelSprite([
        "....kkkkkkkk....",
        "...kTTTTTTTtk...",
        "...kaggggggGk...",
        "...kaGGgGGGGk...",
        "...kaggggggGk...",
        "...kaGGGgGgGk...",
        "...kaggggggGk...",
        "...kaGgGGGgGk...",
        "...kaggggggGk...",
        "...kaGGGGgGGk.f.",
        "...kgggggggGk.w.",
        "..kkkkkkkkkkkkk.",
        ".kaaggggggggGGk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 抄書房：木骨泥牆、標籤色的四坡頂上一座亮著的燈亭；大窗裡一張書桌，桌上點著蠟燭
    static let scriptorium = PixelSprite([
        ".......kkkk.......",
        ".......kfok.......",
        ".....kkkkkkkk.....",
        "....kTTTTtTTTk....",
        "...kTTtTTTTTtTk...",
        "..kTTTTTtTTTTtTk..",
        ".kTTtTTTTTTtTTTtk.",
        "kttttttttttttttttk",
        ".kBBBBBBBBBBBBBBk.",
        ".kBckkkkkkckkkkBk.",
        ".kBckffonkcknnkBk.",
        ".kBckfwfnkcknnkBk.",
        ".kBckbbbbkckndkBk.",
        ".kBckkkkkkcknnkBk.",
        ".kBBBBBBBBBknnkBk.",
        ".kBcccBcccBknnkBk.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 圖書館：白石柱廊、標籤色的三角山牆嵌著金色的書徽，柱子中間的窗透著燈光
    static let library = PixelSprite([
        "........kk........",
        ".......kddk.......",
        "......kkTTkk......",
        "....kkTTTTTTkk....",
        "..kkTTTTddTTTtkk..",
        "kkTTTTTTddTTTTTtkk",
        "kttttttttttttttttk",
        "kkkkkkkkkkkkkkkkkk",
        ".kaaaaaaaaaaaaaAk.",
        ".kkkkkkkkkkkkkkkk.",
        ".kaAGGaAGGaAGGaAk.",
        ".kaAffaAGGaAffaAk.",
        ".kaAffaAnnaAffaAk.",
        ".kaAGGaAnnaAGGaAk.",
        ".kaAGGaAnfaAGGaAk.",
        ".kaAGGaAnnaAGGaAk.",
        ".kAAGGAAnnAAGGAAk.",
        ".kaaaaaaaaaaaaaAk.",
        "kaaaaaaaaaaaaaaaAk",
        "kkkkkkkkkkkkkkkkkk",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [mural, knots, tablet, scriptorium, library]
}
