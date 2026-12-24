import SwiftUI

/// 從下面滑上來的半頁換成像素介面之後自己的尺寸與字（介面改版 DD3）。
/// 數字照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的
/// mkBuild、mkSite、mkDone、mkPlant、mkSwap）。稿子的線畫在盒子外面；這裡的尺寸都是線裡面的。
/// 顏色全部用 Tokens.Pixel 的，這裡不另外加色。
extension Tokens {
    enum PixelSheet {
        // MARK: 外殼與標題

        /// 標題的字：比系統的粗，才壓得住上緣那兩條線
        static let titleFont = Pixel.fontBig
        /// 半頁裡一句說明、小標的字（次要的字色）
        static let noteFont = Fonts.sub
        static let capFont = Fonts.caption.weight(.bold)

        // MARK: 清單的一列

        /// 列最少多高：蓋什麼那張、換物資那張、這幾趟蓋的那一區
        static let rowTall: CGFloat = 60
        static let swapRowTall: CGFloat = 56
        static let sourceRowTall: CGFloat = 30
        /// 列裡的名字、右邊那幾個字（「你有 125」）
        static let rowFont = Fonts.bodyStrong
        static let tailFont = Fonts.chipSmall.weight(.bold)
        /// 列最前面的小圖框（細線）線裡面的邊長；工地與蓋好的那張大圖框（粗線）
        static let tile: CGFloat = 44
        static let tileLarge: CGFloat = 72
        /// 大圖框到右邊那幾行字
        static let tileGap: CGFloat = 14

        // MARK: 色塊與進度條

        /// 色塊線裡面的邊長：一行小字前面的、換物資列前面的（線粗一階）、選標籤色那一排的
        static let swatchSmall: CGFloat = 8
        static let swatchMid: CGFloat = 14
        static let swatchPick: CGFloat = 28
        /// 進度條線裡面多高
        static let bar: CGFloat = 10

        // MARK: 選地那一條

        static let plantFont = Fonts.bodyStrong.weight(.heavy)
    }
}
