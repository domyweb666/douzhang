import SwiftUI

/// 三個小圓點的尺寸（12-13 改版 C；同一天多米說「像別的 app 那樣變小點，並改為放在上方」）。
/// 看得到的是一個小膠囊底包住三顆小點（約 60×22）；點得到的範圍照舊是手指那麼大。
extension Tokens {
    enum PageDots {
        /// 一顆圓點多大
        static let dot: CGFloat = 6
        /// 圓點中心相隔多遠
        static let pitch: CGFloat = 12
        /// 包住三顆點的小膠囊
        static let capsuleWidth: CGFloat = 60
        static let capsuleHeight: CGFloat = 22
        /// 膠囊底（卡片色）有多不透明：番茄從上面掉下來時透一點，不整塊擋住
        static let backdrop = 0.9
        /// 一顆圓點點得到的範圍（手指那麼大）：三格並排，各管一頁
        static let hit = Shape.tapMin
        /// 各頁最上面讓給圓點的那一條多高。點得到的範圍比它高，上下各多出 (hit − band) / 2，
        /// 往下那一截落在大標題上面的空白裡（Layout.pageTop 40 ≥ band 28 ＋ 8）
        static let band: CGFloat = 28
    }
}
