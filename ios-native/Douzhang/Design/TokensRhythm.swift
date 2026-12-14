import SwiftUI

/// 番茄工作法頁最上面那張示意圖（12-15，比較稿 B 番茄串）的尺寸。
extension Tokens {
    enum RhythmChain {
        /// 一顆番茄多大；排不下時換小一號那排（ViewThatFits）
        static let tomato: CGFloat = 30
        static let tomatoCompact: CGFloat = 24
        /// 智能計時那排番茄有大有小：面積跟分鐘走（半徑跟√分鐘走），最大到最短那顆的這麼多倍
        static let tomatoMaxRatio = 1.4
        /// 番茄與膠囊之間至少隔這麼多；有多的空間平均分掉
        static let gap: CGFloat = 2
        /// 那一排的高度：留最大那顆番茄加下面一行字，換模式時卡片不跳
        static let chainHeight: CGFloat = 64
        /// 不計時的膠囊：虛線框
        static let openStroke = StrokeStyle(lineWidth: 1.5, dash: [4, 3])

        /// 這顆畫多大。shortest＝這一排最短那顆做幾分；每顆一樣長時就是原本的大小。
        static func size(minutes: Double, shortest: Double, compact: Bool) -> CGFloat {
            let base = compact ? tomatoCompact : tomato
            guard shortest > 0 else { return base }
            let ratio = min(tomatoMaxRatio, max(1, (minutes / shortest).squareRoot()))
            return base * CGFloat(ratio)
        }
    }
}
