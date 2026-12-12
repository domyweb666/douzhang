import SwiftUI

/// 12-13 改版 C：底部三個小圓點的尺寸（照比較稿第二區 B 版）。
extension Tokens {
    enum PageDots {
        /// 一顆圓點多大
        static let dot: CGFloat = 8
        /// 一顆圓點點得到的範圍（手指那麼大）。三格並排不重疊，所以圓點中心相隔也是這麼寬
        static let hit = Shape.tapMin
        /// 整排多高：跟點得到的範圍一樣
        static let bar = Shape.tapMin
        /// 番茄架、設定捲到圓點底下時，圓點後面墊的那塊底色（畫布色）有多不透明
        static let backdrop = 0.92
    }
}
