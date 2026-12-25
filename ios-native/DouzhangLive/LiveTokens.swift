import SwiftUI
import UIKit

/// 鎖定畫面與動態島的設計代號。擴充編不進 app 的 Tokens.swift（它連著整份資料型別），
/// 中性色、字級、間距直接用 Domy Design System（DomyTokens.swift 也編進擴充），跟 app 用的是同一組；
/// 標籤色由 app 從 Tokens.Tomato（跟著主題）抄進卡片（LiveCard.tint），這裡只把色碼變回顏色。
enum LiveTokens {
    // MARK: 顏色

    /// 卡片底：藕紫（預設主題）的底色。擴充拿不到 app 現在選的主題（ThemeState 在 app 裡），
    /// 固定用預設那套的奶油白／近黑（Themes.swift 的 plum.background，12-15 換的）；標籤色由 app 抄進卡片
    static let paper = Color(domyLight: 0xF6F3ED, domyDark: 0x141115)
    /// 字：跟 Tokens.Colors.textPrimary 同一個
    static let text = DomyTokens.Neutral.textPrimary
    /// 開始鈕：膠囊，跟 Tokens.Colors.fillButton 同一個。標籤色只准畫色塊，不當按鈕色
    static let pill = DomyTokens.Neutral.surfaceMuted
    /// 色塊外面那圈線：跟 app 的 Tokens.Pixel.line 同一組
    static let line = Color(domyLight: 0x2B2329, domyDark: 0xA8946F)
    /// 動態島上的線：底永遠是黑的，淺色模式也用深色那個，深線在黑底上看不到
    static let islandLine = Color(domyLight: 0xA8946F, domyDark: 0xA8946F)

    static func color(_ hex: UInt32) -> Color {
        Color(uiColor: UIColor(domyHex: hex))
    }

    // MARK: 字

    /// 標籤名那一行、靈動島縮起來時右邊的字
    static let small = DomyTokens.TypeScale.footnote.font.weight(.semibold)
    /// 倒數、熟了、休息中的大字：數字等寬，倒數時不左右晃
    static let big = DomyTokens.TypeScale.largeTitle.font.monospacedDigit()
    /// 今天幾顆、一顆多長那一行
    static let row = DomyTokens.TypeScale.subheadline.font.monospacedDigit()
    static let button = DomyTokens.TypeScale.headline.font
    /// 鎖定畫面只給 160 點高，字級放到這裡為止（照米說）
    static let largestType = DynamicTypeSize.accessibility2
    /// 字級開很大時寧可縮小，不要被切掉
    static let smallestScale = 0.6

    // MARK: 間距與尺寸

    static let pad = DomyTokens.Space.s4
    static let gap = DomyTokens.Space.s2
    static let tight = DomyTokens.Space.s1
    static let pillWide = DomyTokens.Space.s5
    static let pillTall = DomyTokens.Space.s2
    /// 標籤的色塊線裡面的邊長：標籤名前面、今天幾趟前面（跟 app 的 Tokens.Pixel.swatch 同一個數）
    static let swatchSmall: CGFloat = 10
    /// 靈動島縮起來時左邊、最小那顆圓裡的：連線剛好 18
    static let swatchCompact: CGFloat = 14
    /// 色塊外面那圈線多粗（跟 app 的 Tokens.Pixel.unitSmall 同一個數）
    static let swatchEdge: CGFloat = 2
}
