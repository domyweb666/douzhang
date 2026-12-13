import SwiftUI

/// 一套主題換掉的那幾個顏色。每個 Color 都帶淺色、深色兩個值，跟著外觀切換。
/// 欄名是番茄帳的角色名（Tokens.Colors 同名）；蒜日子的叫法寫在每一欄後面。
/// 番茄的四色（tomatoes）12-13 起也跟著主題換，淺色、深色各一個值（12-13 晚上換成每套調亮的一組）。
/// 不跟主題換的：欄框、淡紅底、停用字、影子（Tokens.Colors），葉子與描邊墨色（Tokens.Tomato），聚焦模式（Tokens.Zen）。
struct ThemePalette {
    let id: ThemeID
    /// bg
    let background: Color
    let card: Color
    /// muted：第二顆按鈕、沒選中的膠囊
    let fillButton: Color
    let separator: Color
    /// ink、sub、tertiary
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let accent: Color
    let onAccent: Color
    /// strong：可點的強調文字、選中的字
    let accentText: Color
    /// 選中的膠囊、選中的那天
    let soft: Color
    /// destructive
    let danger: Color
    /// 四色番茄（標籤色）：上面的字照填色挑白字或深字（TagShades.swift 的 onBody）
    let tomatoes: TomatoTints

    var name: String {
        Words.themeName(id)
    }

    var note: String {
        Words.themeNote(id)
    }
}

extension ThemePalette {
    /// 主題頁的順序
    static let all: [ThemePalette] = [
        .sage, .hongdou, .qingci, .lanran, .shibing, .yuni, .shuimo,
    ]

    static func find(_ id: ThemeID) -> ThemePalette {
        all.first { $0.id == id } ?? .sage
    }

    private static func pair(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(domyLight: light, domyDark: dark)
    }

    // 七套照抄蒜日子的 App/Support/Theme.swift，順序、色碼一字不改（12-13 對過一次）。
    // 鼠尾草（預設、免費）的中性色與產品色指向 Domy 的值（跟蒜日子一樣）。
    // tomatoes 是設計稿 M 的「調亮」那組（同色相提高彩度與亮度，順序工作、生活、娛樂、休息）：
    // 淺色值照抄，深色值是淺色值往白 #FFFFFF 混 22% 四捨五入。上面的字照填色自動挑（TagShadeTests 驗 4.5）。

    static let sage = ThemePalette(
        id: .sage,
        background: DomyTheme.sage.canvas,
        card: DomyTokens.Neutral.surface,
        fillButton: DomyTokens.Neutral.surfaceMuted,
        separator: DomyTokens.Neutral.separator,
        textPrimary: DomyTokens.Neutral.textPrimary,
        textSecondary: DomyTokens.Neutral.textSecondary,
        textTertiary: DomyTokens.Neutral.textTertiary,
        accent: DomyTheme.sage.accent,
        onAccent: DomyTheme.sage.onAccent,
        accentText: DomyTheme.sage.strong,
        soft: DomyTheme.sage.soft,
        danger: DomyTokens.Neutral.destructive,
        tomatoes: TomatoTints(
            work: (0x8A6FD8, 0xA48FE1),
            life: (0x3F8FE8, 0x69A8ED),
            play: (0xEC5B3A, 0xF07F65),
            rest: (0xEDB02A, 0xF1C159)
        )
    )

    static let hongdou = ThemePalette(
        id: .hongdou,
        background: pair(0xF6F1EC, 0x161111),
        card: pair(0xFFFDFB, 0x221A1A),
        fillButton: pair(0xEDE4DC, 0x302626),
        separator: pair(0xE6DBD2, 0x3D3131),
        textPrimary: pair(0x2A1F1F, 0xF6EEEC),
        textSecondary: pair(0x6B5C5A, 0xB3A3A1),
        textTertiary: pair(0xA8999A, 0x6E5F5E),
        accent: pair(0x96484E, 0xE3A1A5),
        onAccent: pair(0xFFFFFF, 0x2E1215),
        accentText: pair(0x7C383E, 0xF0C4C6),
        soft: pair(0xF3E1E0, 0x3D2527),
        danger: pair(0xA3271F, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x6C80DC, 0x8C9CE4),
            life: (0x23A597, 0x53B9AE),
            play: (0xE8543A, 0xED7A65),
            rest: (0xE9AA2C, 0xEEBD5A)
        )
    )

    static let qingci = ThemePalette(
        id: .qingci,
        background: pair(0xEFF4F2, 0x0C1413),
        card: pair(0xFFFFFF, 0x152120),
        fillButton: pair(0xE2EAE7, 0x213130),
        separator: pair(0xDAE3E0, 0x2C3F3D),
        textPrimary: pair(0x17201F, 0xEEF5F3),
        textSecondary: pair(0x586664, 0x9FB0AD),
        textTertiary: pair(0x9AA6A4, 0x5C6D6A),
        accent: pair(0x2F6F73, 0x8FCBC9),
        onAccent: pair(0xFFFFFF, 0x0B2526),
        accentText: pair(0x245A5E, 0xB9E1DF),
        soft: pair(0xDCEBEA, 0x1C3536),
        danger: pair(0xC4372C, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x6F6FE6, 0x8F8FEC),
            life: (0x2F92EA, 0x5DAAEF),
            play: (0xEF6646, 0xF3886F),
            rest: (0x9DBA2E, 0xB3C95C)
        )
    )

    static let lanran = ThemePalette(
        id: .lanran,
        background: pair(0xF1F3F8, 0x0B0E1A),
        card: pair(0xFFFFFF, 0x151A2B),
        fillButton: pair(0xE4E7F0, 0x20273D),
        separator: pair(0xDBDFEA, 0x2B334D),
        textPrimary: pair(0x161A2B, 0xEEF0F8),
        textSecondary: pair(0x5A6078, 0xA2A9C2),
        textTertiary: pair(0x9BA0B3, 0x5E6682),
        accent: pair(0x34478C, 0xA9B8F0),
        onAccent: pair(0xFFFFFF, 0x0F1A40),
        accentText: pair(0x27376F, 0xCBD5F8),
        soft: pair(0xDFE4F5, 0x1F2A52),
        danger: pair(0xC4372C, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x9063E4, 0xA885EA),
            life: (0x14A3BD, 0x48B7CC),
            play: (0xF2603A, 0xF58365),
            rest: (0xEDAA26, 0xF1BD56)
        )
    )

    static let shibing = ThemePalette(
        id: .shibing,
        background: pair(0xF8F2E9, 0x17110B),
        card: pair(0xFFFDF9, 0x231A12),
        fillButton: pair(0xEFE5D6, 0x32261B),
        separator: pair(0xE8DCCB, 0x403124),
        textPrimary: pair(0x2B1E14, 0xF8EFE6),
        textSecondary: pair(0x6E5D4E, 0xB8A796),
        textTertiary: pair(0xAD9E90, 0x705F50),
        accent: pair(0xB24A1C, 0xF0A070),
        onAccent: pair(0xFFFFFF, 0x3A1503),
        accentText: pair(0x8F3A14, 0xF7C3A3),
        soft: pair(0xFAE3D3, 0x432814),
        danger: pair(0xA3271F, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x7A6EE4, 0x978EEA),
            life: (0x2F98D6, 0x5DAFDF),
            play: (0xE44E8E, 0xEA75A7),
            rest: (0x8DB834, 0xA6C861)
        )
    )

    static let yuni = ThemePalette(
        id: .yuni,
        background: pair(0xF4F2F6, 0x110E15),
        card: pair(0xFFFFFF, 0x1C1822),
        fillButton: pair(0xE9E5EE, 0x2A2533),
        separator: pair(0xE0DBE6, 0x373142),
        textPrimary: pair(0x1F1A26, 0xF3EFF8),
        textSecondary: pair(0x635C6E, 0xACA4BA),
        textTertiary: pair(0xA39DAD, 0x665E73),
        accent: pair(0x6E5494, 0xC5AEEA),
        onAccent: pair(0xFFFFFF, 0x22143A),
        accentText: pair(0x59427B, 0xDDCEF5),
        soft: pair(0xEAE2F4, 0x2E2444),
        danger: pair(0xC4372C, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x4C89E6, 0x73A3EC),
            life: (0x24B08A, 0x54C1A4),
            play: (0xF0685C, 0xF38980),
            rest: (0xEBB12A, 0xEFC259)
        )
    )

    static let shuimo = ThemePalette(
        id: .shuimo,
        background: pair(0xF4F2ED, 0x0E0E0D),
        card: pair(0xFCFBF8, 0x1A1A18),
        fillButton: pair(0xE9E6DF, 0x282826),
        separator: pair(0xDEDAD1, 0x363633),
        textPrimary: pair(0x1A1A1A, 0xF2F0EB),
        textSecondary: pair(0x5F5C56, 0xA8A59D),
        textTertiary: pair(0xA5A198, 0x62605A),
        accent: pair(0x1F1F1F, 0xF2F0EB),
        onAccent: pair(0xFFFFFF, 0x1A1A18),
        accentText: pair(0x1A1A1A, 0xFFFFFF),
        soft: pair(0xE3DFD6, 0x2E2D2A),
        danger: pair(0xC4372C, 0xFF6B5E),
        tomatoes: TomatoTints(
            work: (0x4E70A0, 0x758FB5),
            life: (0x6C9E46, 0x8CB36F),
            play: (0xE33E28, 0xE96857),
            rest: (0xCF9A48, 0xDAB070)
        )
    )
}
