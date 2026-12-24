import SwiftUI

/// 科技樹那一頁不跟樣子換的尺寸與快慢：幾排、分頁多寬多高、說明卡多高、付得起那圈光。
/// 12-24 介面改版（DD5）換成像素介面之後，方塊、牌子、連線、顏色都搬到 Tokens.PixelTree；
/// 金框與淡金底用 Tokens.Pixel 的 gold、goldSoft（這裡原本那一組金色與灰色拿掉了）。
extension Tokens {
    enum TreePage {
        // MARK: 節點

        /// 名字放不下時字最多縮到幾倍
        static let nameShrink: CGFloat = 0.7
        /// 付得起的那一圈光：多淡、平常與放大各是方塊的幾倍、多快（Motion.transition 的幾倍速）
        static let haloFade = 0.3
        static let haloRest: CGFloat = 1.12
        static let haloWide: CGFloat = 1.26
        static let pulse = Motion.transition.speed(0.3)

        // MARK: 格子

        /// 一條線幾排
        static let rows = 5
        /// 欄頭那一行多高（跟著字級放大）
        static let head: CGFloat = 18

        // MARK: 分頁

        /// 一顆分頁線裡面最窄、最寬、最少多高
        static let tabWide: CGFloat = 52
        static let tabMost: CGFloat = 104
        static let tabTall: CGFloat = 46

        // MARK: 說明卡

        /// 最矮多高（沒選任何一顆時也是這麼高）、最多佔這一頁的幾成（再多就在卡片裡捲）
        static let cardMin: CGFloat = 132
        static let cardShare: CGFloat = 0.5
    }
}
