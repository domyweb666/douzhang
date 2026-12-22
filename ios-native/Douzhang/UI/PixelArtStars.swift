/// 星辰之神（學習）：曆法石 → 算數板 → 觀星台 → 渾天儀 → 天文塔。T、t 是那條線的標籤色。
enum PixelArtStars {
    /// 曆法石：三塊立石，中間那塊刻著標籤色的太陽
    static let sunstone = PixelSprite([
        ".....kkkkkk.....",
        "....kaagggGk....",
        "....kagTTgGk....",
        "....kgTTTTGk....",
        "....kagTTgGk....",
        ".kk.kgggggGk.kk.",
        "kagkkagggGGkkagk",
        "kggGkggGggGkggGk",
        "kagGkagggGGkagGk",
        "kgGGkggGggGkgGGk",
        "kggGkgggGGGkggGk",
        "lkkkkkkkkkkkkkkl",
    ])

    /// 算數板：木框裡三根桿子，串著標籤色與金色的珠子
    static let abacus = PixelSprite([
        "kkkkkkkkkkkkkkkk",
        "kbbbbbbbbbbbbbBk",
        "kbTTddccccTTddBk",
        "kbttMMnnnnttMMBk",
        "kbccccccccccccBk",
        "kbddccccTTddTTBk",
        "kbMMnnnnttMMttBk",
        "kbccccccccccccBk",
        "kbTTddTTccccddBk",
        "kbttMMttnnnnMMBk",
        "kbBBBBBBBBBBBBBk",
        "kkkkkkkkkkkkkkkk",
        ".kbBk......kbBk.",
        "kkbBkk....kkbBkk",
    ])

    /// 觀星台：石塔、標籤色圓頂開了一道縫伸出青銅望遠鏡，天上一顆星
    static let observatory = PixelSprite([
        ".f...........d..",
        "fwf.........m...",
        ".f..kkkkkkkm....",
        "...kTTTTTnmTk..f",
        "..kTTTTTTnnTtk..",
        "..kTTTTTTnnttk..",
        ".kttttttttttttk.",
        "...kaggggggGk...",
        "...kggGggggGk...",
        "...kakkkgGgGk...",
        "...kgkfkgggGk...",
        "...kakkkggGGk...",
        "...kggGgkkkkk...",
        "...kagggknnkk...",
        "...kgGggknnkk...",
        "..kkkkkkkkkkkk..",
    ])

    /// 渾天儀：石座上一個金色大環，中間橫一條標籤色的赤道環、斜一根軸，軸心一顆金球
    static let armillary = PixelSprite([
        "......kkkkkk......",
        "....kkddddddkk....",
        "...kdd......mmk...",
        "...kd......M.mk...",
        "..kd......M...mk..",
        "..kd.....M....mk..",
        "..kTTTTTfdTTTTTk..",
        "..ktttttdMtttttk..",
        "..km....M.....Mk..",
        "..km...M......Mk..",
        "...km.M......Mk...",
        "...kmm......MMk...",
        "....kkmmMMMMkk....",
        "......kkkkkk......",
        ".......kmMk.......",
        "....kaaaaaaAAk....",
        "...kagggggggGGk...",
        "...kkkkkkkkkkkk...",
    ])

    /// 天文塔：高高的白石塔，腰上一圈標籤色；塔頂的觀景台上是圓頂與望遠鏡，夜裡窗都亮著
    static let skytower = PixelSprite([
        ".f............d...",
        "fwf...kkkkkk.m....",
        ".f..kkTTTTTTmk....",
        "...kTTTTTTnmTtk..f",
        "...kTTTTTTnnttk...",
        "..kkkkkkkkkkkkkk..",
        "..kaaaaaaaaaaaAk..",
        "...kkkkkkkkkkkk...",
        ".....kaggggGk.....",
        ".....kagkkgGk.....",
        ".....kagffgGk.....",
        ".....kaggggGk.....",
        ".....kTTTTTtk.....",
        ".....kagGggGk.....",
        ".....kagkkgGk.....",
        ".....kagffgGk.....",
        "....kkaggggGkk....",
        "...kaagkkkkgGGk...",
        "...kaggknnkgGGk...",
        "...kkkkkkkkkkkk...",
    ])

    /// 第 1 到第 5 棟
    static let all: [PixelSprite] = [sunstone, abacus, observatory, armillary, skytower]
}
