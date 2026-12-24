import SwiftUI

/// 設定頁與從它進去的頁面（成就、主題、專注節奏、完整版、新功能）換成像素介面之後自己的尺寸與顏色
/// （介面改版 DD6）。數字照設計稿的產生程式
/// （.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 mkSettings、mkSettingsMore、mkRhythm、mkFull、mkNew）。
/// 列高都是「最少多高」：字跟著系統字級放大時整列跟著長高。
extension Tokens {
    enum PixelSettings {
        // MARK: 列

        /// 一般的列、標籤那幾列、專注節奏三種休息那幾列（兩行字）最少多高
        static let rowTall: CGFloat = 52
        static let tagRowTall: CGFloat = 56
        static let modeRowTall: CGFloat = 64
        /// 一列裡東西與東西中間
        static let rowGap = Space.m
        /// 列名、右邊的值、區塊標題、說明的小字、小標
        static let rowFont = Fonts.body.weight(.bold)
        static let valueFont = Fonts.sub.weight(.medium)
        static let headFont = Fonts.bodyStrong.weight(.heavy)
        static let noteFont = Fonts.caption.weight(.medium)
        static let capFont = Fonts.caption.weight(.bold)

        // MARK: 小圖示（8×8 格，只給 8 的整數倍）

        /// 列尾的箭頭、勾、鎖；選中那一列的勾
        static let glyph: CGFloat = 16
        static let glyphBig: CGFloat = 24
        /// 完整版五樣前面那個勾的小框、主題色塊右下角的鎖：線裡面的邊長
        static let checkBox: CGFloat = 20
        static let lockBox: CGFloat = 16
        /// 鎖往色塊外面凸出多少
        static let lockShift: CGFloat = 5

        // MARK: 標籤、主題

        /// 標籤那一列前面的色塊（線是一個 unit）
        static let tagSwatch: CGFloat = 14
        /// 主題卡上一套的色塊線裡面的邊長（稿子 34；七個加選取框在 375 點寬的手機排不下，收成 30）；
        /// 主題頁一列前面的大色塊、後面四個小色塊
        static let themeChip: CGFloat = 30
        static let themeSwatch: CGFloat = 40
        static let themeBit: CGFloat = 8

        // MARK: 成就（土色的面板，字固定是亮的）

        /// 土色面板上的小卡、拿到那一條
        static let badge = TintPair(0x73523F, 0x33251C).color
        /// 土色上的字、次要的字、更淡的字
        static let onSoil = TintPair(0xF4E9CF, 0xF2E8DA).color
        static let onSoilSub = TintPair(0xE2D3B0, 0xC4B59C).color
        static let onSoilDim = TintPair(0xC4AE8A, 0x9C8E78).color
        /// 金色鈕、「新」上面的字（金色淺深都是亮的，字固定用深的）
        static let onGold = TintPair(0x2B2329, 0x2B2329).color

        // MARK: 專注節奏的示意圖

        /// 一趟的色塊線裡面的邊長（線是一個 unit）；排不下時小一號
        static let stepSwatch: CGFloat = 16
        static let stepSwatchSmall: CGFloat = 12
        /// 休息那個小框左右留白、線裡面最少多高
        static let restPad: CGFloat = 5
        static let restTall: CGFloat = 20

        /// 這一趟的色塊畫多大：跟原本旗子同一個比例（做越久越大，最大到 RhythmChain.tomatoMaxRatio 倍），
        /// 對到整數點，邊才不糊。每趟一樣長時就是 stepSwatch（小一號那排是 stepSwatchSmall）。
        static func stepSide(minutes: Double, shortest: Double, compact: Bool) -> CGFloat {
            let base = compact ? stepSwatchSmall : stepSwatch
            let usual = compact ? RhythmChain.tomatoCompact : RhythmChain.tomato
            let grown = RhythmChain.size(minutes: minutes, shortest: shortest, compact: compact)
            return (base * grown / usual).rounded()
        }

        // MARK: 完整版

        /// 下面決定的那一塊：上緣那條線下面留多少
        static let offerTop: CGFloat = 14
    }
}
