/// 力量之神（運動）：狩獵場 → 馬廄 → 競技場 → 武器庫 → 凱旋門。T、t 是那條線的標籤色。
enum PixelArtStrength {
    /// 狩獵場：三腳木架上一面箭靶，圈是標籤色，靶心插著一支箭
    static let range = PixelSprite([
        "......kkkk..Bw..",
        "....kkTTTTkBw...",
        "....kTccccBk....",
        "...kTccTTBcTk...",
        "...kTcTdkTcTk...",
        "...kTcTdMTctk...",
        "...kTccTtcctk...",
        "....kTcccttk....",
        "....kkttttkk....",
        "......kkkk......",
        ".....kbkkBk.....",
        "....kbk..kBk....",
        "...kbk....kBk...",
        "..kbk......kBk..",
    ])

    /// 馬廄：標籤色屋頂，半截門上探出一匹白馬，旁邊一堆乾草
    static let stable = PixelSprite([
        "..kkkkkkkkkkkk..",
        ".kTTTTTTTTTTTtk.",
        "kTTtTTTtTTTtTTtk",
        "kttttttttttttttk",
        ".kkkkkkkkkkkkkk.",
        ".kbbkkkkkkbbbBk.",
        ".kbbknnahkbbbBk.",
        ".kbBknakAkbybBk.",
        ".kbbkaaaAkyyyBk.",
        ".kbbkSannkyYyyk.",
        ".kbBkkkkkkyyYyk.",
        ".kbbkbBbBkYyyYk.",
        ".kkkkkkkkkkkkkk.",
    ])

    /// 競技場：兩層拱門的石看台，上面插著兩面標籤色的旗
    static let arena = PixelSprite([
        "..kTT........kTT",
        "..kTt........kTt",
        "..k..........k..",
        "kkkkkkkkkkkkkkkk",
        "kaaaaaaaaaaaaaAk",
        "kckkckkckkckkcAk",
        "kcnncnncnncnncAk",
        "kcnncnncnncnncAk",
        "kaaaaaaaaaaaaaAk",
        "kAAAAAAAAAAAAAAk",
        "kckkckkckkckkcAk",
        "kcnncnncnncnncAk",
        "kcnncnncnncnncAk",
        "kcnncnncnncnncAk",
        "kkkkkkkkkkkkkkkk",
    ])

    /// 武器庫：有垛口的石堡，鐵箍的大門上掛一面標籤色的盾，兩旁立著繫了旗的長矛
    static let armory = PixelSprite([
        ".i..............i.",
        ".I..............I.",
        ".bTT..........TTb.",
        ".bTt..........Ttb.",
        ".b.kkk.kkkk.kkk.b.",
        ".b.kgkkkggkkkgk.b.",
        ".b.kaggggggggGk.b.",
        ".b.kaggkkkkggGk.b.",
        ".b.kagGkTTkggGk.b.",
        ".b.kaggkTtkGgGk.b.",
        ".b.kaGggkkgggGk.b.",
        ".b.kagkkkkkkgGk.b.",
        ".b.kagkbBbBkGGk.b.",
        ".b.kagkIIIIkgGk.b.",
        ".b.kaGkbBbBkgGk.b.",
        ".b.kagkbBdBkgGk.b.",
        ".b.kagkIIIIkgGk.b.",
        ".kkkkkkkkkkkkkkkk.",
    ])

    /// 凱旋門：白石砌的大拱門，門額一整條標籤色，頂上立著金色的雕像
    static let arch = PixelSprite([
        "......d.dd.d......",
        "......dddddd......",
        ".......MddM.......",
        ".kkkkkkkkkkkkkkkk.",
        ".kaaaaaaaaaaaaaAk.",
        "..kaTTTTTTTTTtAk..",
        "..kattttttttttAk..",
        ".kkkkkkkkkkkkkkkk.",
        ".kaaaaaaaaaaaaaAk.",
        "..kkkkkkkkkkkkkk..",
        "..kaaaaaaaaaaaAk..",
        "..kaaaakkkkaaaAk..",
        "..kaaAk....kaaAk..",
        "..kaaAk....kaaAk..",
        "..kaAAk....kaAAk..",
        "..kaaAk....kaaAk..",
        "..kaaAk....kaaAk..",
        "..kaAAk....kaAAk..",
        ".kaaaak....kaaaAk.",
        ".kkkkkk....kkkkkk.",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [range, stable, arena, armory, arch]
}
