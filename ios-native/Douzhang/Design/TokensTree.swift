import SwiftUI

/// 科技樹那一頁自己的尺寸、顏色、快慢。字級、間距、其他顏色照舊用 Tokens 的代號。
/// 金框與灰底不跟主題換：每色淺色、深色外觀各一個值，狀態另外有勾、「?」與小字，不只靠顏色分。
extension Tokens {
    enum TreePage {
        // MARK: 節點

        /// 節點方塊的邊長（手指至少要 44）、圓角、框多粗
        static let node: CGFloat = 46
        static let nodeRadius: CGFloat = 12
        static let nodeEdge: CGFloat = 2.5
        /// 方塊裡那張房子的小圖
        static let nodeIcon: CGFloat = 38
        /// 方塊到名字、名字到小字
        static let labelGap: CGFloat = 2
        /// 名字放不下時字最多縮到幾倍
        static let nameShrink: CGFloat = 0.7
        /// 右下那個勾：圓多大、往外凸多少、勾離圓邊多少
        static let check: CGFloat = 17
        static let checkShift: CGFloat = 6
        static let checkPad: CGFloat = 4.5
        /// 選著的那一圈：多粗、離方塊多遠
        static let pickRing: CGFloat = 3
        static let pickGap: CGFloat = 2
        /// 蓋好的房子底色是標籤色的幾成：整塊標籤色會吃掉同一個顏色的小圖
        static let builtFill = 0.35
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
        /// 一排的最上面到方塊
        static let rowPad: CGFloat = 2
        /// 名字與小字兩行一共多高（跟著字級放大）
        static let labels: CGFloat = 30
        /// 連線：多粗、虛線畫多長空多長、離方塊多遠、短於多少就不畫
        static let rope: CGFloat = 3
        static let ropeDash: [CGFloat] = [3, 6]
        static let ropeGap: CGFloat = 4
        static let ropeMin: CGFloat = 4

        // MARK: 分頁

        /// 一顆分頁最窄、最寬、多高、圓角
        static let tabWide: CGFloat = 52
        static let tabMost: CGFloat = 104
        static let tabTall: CGFloat = 48
        static let tabRadius: CGFloat = 12
        /// 有點得起的節點時右上那個小圓點（金色，不是紅的）：多大、離角落多遠
        static let hotDot: CGFloat = 7
        static let hotInset: CGFloat = 4

        // MARK: 說明卡

        /// 最矮多高（沒選任何一顆時也是這麼高）、最多佔這一頁的幾成（再多就在卡片裡捲）
        static let cardMin: CGFloat = 132
        static let cardShare: CGFloat = 0.5

        // MARK: 顏色

        /// 現在可以點的：框與小圓點、淡金底、底上的字
        static let gold = TintPair(0xE0A100, 0xF2C94C).color
        static let goldSoft = TintPair(0xFFF7DC, 0x3D3113).color
        static let goldInk = TintPair(0x7A5A00, 0xFFE08A).color
        /// 還沒輪到的：底、框與虛線、底上的字
        static let dim = TintPair(0xE9E2D6, 0x2C2C2E).color
        static let dimEdge = TintPair(0xCFC6B8, 0x48484A).color
        static let dimInk = TintPair(0x8A8077, 0x98989F).color
    }
}
