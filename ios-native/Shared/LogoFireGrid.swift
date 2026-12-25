/// app 的 logo 營火的格子：14×15 格，一個字一格，「.」不畫，其他字查 Tokens.TribeArt.palette。
/// 格子照 .icon/tools/make_drafts.py 的「營火」，兩邊要一起改。
/// app（UI/LogoFireView.swift 的 LogoFireArt）與小工具（Shared/WidgetGrid.swift）讀同一份。
/// 第二張只動火尖與兩邊的火星，輪流畫就是火在晃；小工具不會動，只畫第一張。
enum LogoFireGrid {
    static let lit = [
        "......rr......",
        "......rrr.....",
        ".....rror.....",
        ".....rooor....",
        "....rrofor.r..",
        "..r.roffoorr..",
        "..rrroffforr..",
        ".rrooffffoorr.",
        ".rroffwwffoor.",
        ".rroffwwffoor.",
        "..rrofffforr..",
        "..kBBrrrrBBk..",
        ".kbbbBBBBbbbk.",
        "kggGkggGGkgGGk",
        ".kkk.kkkk.kkk.",
    ]

    static let litAlt = [
        ".......rr.....",
        "......rrr.....",
        ".....rror.....",
        ".....rooor....",
        "..r.rrofor....",
        "....roffoor.r.",
        "..rrroffforr..",
        ".rrooffffoorr.",
        ".rroffwwffoor.",
        ".rroffwwffoor.",
        "..rrofffforr..",
        "..kBBrrrrBBk..",
        ".kbbbBBBBbbbk.",
        "kggGkggGGkgGGk",
        ".kkk.kkkk.kkk.",
    ]
}
