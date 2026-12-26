import SwiftUI

/// 換時代那條布條（II 第二批丙）：紅布、兩排金釘、上下各一根桿子。單位都是點，
/// 照可玩原型（.vibe/update-feel-1220/II-動畫第二批/src.html 的 banner）。
/// 什麼時候展開、收多久在 TokensEra.swift。還沒在真機上調過。
extension Tokens {
    enum Flag {
        // MARK: 大小

        /// 一格幾點；布條多寬、全開多高
        static let cell: CGFloat = 3
        static let wide: CGFloat = 276
        static let tall: CGFloat = 147
        /// 左右的邊多寬、中間那塊亮一點的紅往內縮多少
        static let edge: CGFloat = 3
        static let inset: CGFloat = 9
        /// 金釘：一排幾顆、離左右多遠、離上下多遠
        static let studs = 9
        static let studSide: CGFloat = 12
        static let studTop: CGFloat = 12
        /// 桿子多粗、中間的木頭多粗、左右各多出多少、比布多出來幾點
        static let rod: CGFloat = 9
        static let wood: CGFloat = 3
        static let rodOver: CGFloat = 9
        static let rodLift: CGFloat = 3
        /// 兩行字隔多遠、離左右至少多遠；放不下時最多縮到幾成
        static let gap: CGFloat = 9
        static let side: CGFloat = 18
        static let shrink: CGFloat = 0.6

        // MARK: 字與顏色（深淺一樣，邊跟介面的線同色）

        static let title = Tokens.Fonts.title.weight(.heavy)
        static let sub = Tokens.Fonts.chipSmall
        static let cloth = TintPair(0xA8322B, 0xA8322B).color
        static let clothHi = TintPair(0xC4473D, 0xC4473D).color
        static let stud = TintPair(0xF2C14E, 0xF2C14E).color
        static let timber = TintPair(0xB5824F, 0xB5824F).color
        static let titleInk = TintPair(0xFFF6E0, 0xFFF6E0).color
        static let subInk = TintPair(0xFFE3A0, 0xFFE3A0).color
    }
}
