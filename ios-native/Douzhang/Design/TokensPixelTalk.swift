import SwiftUI

/// 村民頭上那句話的泡泡（新手的前兩趟，稿子 FF 題一甲）。
extension Tokens {
    enum PixelTalk {
        /// 離螢幕左右多遠：跟土層上的鈕對齊
        static let side = Pixel.deckSide
        /// 字離框的線：左右、上下
        static let padWide = Space.l
        static let padTall = Space.s
        static let font = Pixel.fontMid
        /// 尾巴一階一格往下縮，縮幾階
        static let tailSteps = 3
        /// 尾巴離泡泡的角至少幾格
        static let tailRoom: CGFloat = 2
    }
}
