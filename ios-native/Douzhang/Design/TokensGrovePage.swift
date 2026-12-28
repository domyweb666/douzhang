import SwiftUI

/// 樹頁（一頁五排、一排六格）的尺寸與格子的顏色（LL 規格 4.1，照原型）。物資自己的顏色在 TokensGrove.swift。
extension Tokens {
    enum GrovePage {
        /// 回部落那個箭頭多大（8×8 格，一格 2 點）
        static let backGlyph: CGFloat = 16

        // MARK: 格子

        /// 一排幾格；字放大到 xxLarge 起改成三格
        static let perRow = 6
        static let perRowBig = 3
        /// 整頁左右離螢幕邊（要放得下選著的那一圈）、格子中間、排與排中間
        static let side: CGFloat = 12
        static let gap: CGFloat = 7
        static let rowGap: CGFloat = 16
        /// 小圖多大：三倍的螢幕一格剛好 5 個像素
        static let icon: CGFloat = 34
        static let tilePadV: CGFloat = 5
        static let nameFont = Fonts.tab.weight(.bold)
        static let underFont = Fonts.tab
        /// 名字放不下（窄的手機）最多縮到幾倍
        static let shrink: CGFloat = 0.75
        /// 選著的那一圈比格子的外緣多出去多少（空一格、圈一格），剛好在 gap 裡
        static let ringOut = Pixel.pickGap + Pixel.unit
        /// 左上「釘」「挑」那塊小牌的左右留白、往左上凸出去多少
        static let tagPad: CGFloat = 3
        static let tagOut: CGFloat = 2

        // MARK: 格子的顏色

        /// 蓋好了的底；現在就能蓋的底與框；還沒開的底與框（圖用 fadedInk 退到紙裡）
        static let builtTint = TintPair(0xD5ECB5, 0x33452A)
        static let readyTint = TintPair(0xFFF1C2, 0x3D3113)
        static let readyEdgeTint = TintPair(0xB67A00, 0xF2C94C)
        static let shutTint = TintPair(0xE6D6AE, 0x1F1A15)
        static let shutEdgeTint = TintPair(0xB7A987, 0x5C503E)
        static let built = builtTint.color
        static let ready = readyTint.color
        static let readyEdge = readyEdgeTint.color
        static let shut = shutTint.color
        static let shutEdge = shutEdgeTint.color
        /// 還沒開的圖：先變灰階，再留幾成
        static let faded = 0.5

        // MARK: 進度條

        /// 線裡面多高、最窄多窄（再窄就換成字一行、條一行）、裝到哪裡那條線多粗
        static let barTall: CGFloat = 12
        static let barLeast: CGFloat = 80
        static let barMark = Pixel.unitSmall
        static let swatch: CGFloat = 10

        // MARK: 下一樣、說明卡

        /// 下一樣那張卡左右的留白、卡離排多遠；說明卡最多佔這一頁的幾成（再多就在卡裡捲）
        static let nextPad: CGFloat = 10
        static let cardShare: CGFloat = 0.56
        static let nameBig = Fonts.title3.weight(.heavy)
        static let barFont = Fonts.sub.weight(.semibold)
    }
}
