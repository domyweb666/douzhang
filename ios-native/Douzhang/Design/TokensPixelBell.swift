import SwiftUI

/// 鈴響時自己的尺寸。畫面跟計時中同一頁（HomeRunPage），位置、間距、土層都用 PixelHome 與 Pixel 的，
/// 這裡只有多出來的那幾樣（12-25 多米選的丙：.vibe/update-feel-1220/FF-新手與鈴響/鈴響丙-做法.md）。
extension Tokens {
    enum PixelBell {
        /// 「這趟走完了」；那一行左右各讓多少，才不會壓到太陽的弧線
        static let titleFont = Fonts.title3.weight(.heavy)
        static let titleSide: CGFloat = 56
        /// 「今天」那條最多蓋掉幾排地
        static let todayRows = 2
        /// 那條跟下面舉著的籃子中間空幾格
        static let sackGap = 2
        /// 念頭、有人找那一列左邊小圖框線裡面的邊長；筆記本上那幾列最多佔多高，再多自己捲
        static let jotBox: CGFloat = 28
        static let jotMost: CGFloat = 140
    }
}
