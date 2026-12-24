import SwiftUI

/// 介面改版 DD8 補漏的那幾塊（最上面那句話、改長度那一頁、標籤半頁）自己的尺寸與字。
/// 顏色全部用 Tokens.Pixel 的，這裡不另外加色。
extension Tokens {
    enum PixelPatch {
        // MARK: 最上面那句話

        /// 字跟原本一樣大、粗一階，才壓得住像素框的線
        static let toastFont = Fonts.sub.weight(.bold)

        // MARK: 改長度那一頁

        /// 標籤名上面那塊標籤色的色塊：線裡面的邊長（線是 Pixel.unit）
        static let dialSwatch: CGFloat = 36
    }
}
