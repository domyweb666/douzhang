import SwiftUI

/// 番茄架行事曆（12-13 照抄蒜日子）的尺寸。數字照蒜日子 Theme.Grid、DayGridView、CalendarScreen 的側邊欄，
/// 與比較稿 .uiux/2026-12-13-改版比較/工作法-頁面-行事曆.html 第三區。
/// 七欄格子一格要塞得下三個中文字，邊距與縫用不了設計系統的階梯，是例外。
extension Tokens {
    /// 標題列：左上選單圓鈕、大字月份、右邊「今天」膠囊與 ‹ ›。
    enum RackHead {
        static let button = Shape.tapMin
        /// 月份放不下時最多縮到幾成（照蒜日子）
        static let shrink: CGFloat = 0.6
        /// 「今天」膠囊的影子
        static let pillShadow = DomyTokens.Elevation.level1
    }

    /// 月檢視：週卡、日期膠囊、方塊、色點、當天面板。
    enum RackGrid {
        /// 月曆離螢幕邊多遠；頁面本身已經留了 Space.screen，畫的時候往外推回來
        static let margin: CGFloat = 8
        static let pull = Space.screen - margin
        static let gap: CGFloat = 3
        /// 週與週之間
        static let weekGap = Space.s
        static let weekRadius = DomyTokens.Radius.xl
        static let dayCircle: CGFloat = 30
        static let dayCircleSmall: CGFloat = 26
        /// 日期字放不下（「12/1」）時最多縮到幾成
        static let dayShrink: CGFloat = 0.7
        /// 選中那天的主色框
        static let ring: CGFloat = 3
        static let dot: CGFloat = 6
        static let dotGap: CGFloat = 2
        /// 攤開的週一格裡的標籤色方塊
        static let chipPadV: CGFloat = 5
        static let chipPadH: CGFloat = 2
        static let chipRadius = DomyTokens.Radius.sm
        static let chipShrink: CGFloat = 0.75
        /// 「還有 N 顆」放不下時最多縮到幾成
        static let moreShrink: CGFloat = 0.6
        /// 作廢：虛線框不填色
        static let voidStroke = StrokeStyle(lineWidth: 1.5, dash: [3, 2])
        /// 當天面板：主色框、離週卡左右多內縮、每列左邊時刻欄寬、標籤色小方塊
        static let panelStroke: CGFloat = 2
        static let panelInset = Space.xs
        static let panelTime: CGFloat = 44
        static let square: CGFloat = 12
        static let squareRadius: CGFloat = 3
        /// 小方塊往下推一點，對齊第一行字的中間
        static let squareTop: CGFloat = 5
        static let rowGap: CGFloat = 2
    }

    /// 週、3 天、天的時間軸（照蒜日子 DayGridView）：左刻度 40、一小時 56。
    enum RackTime {
        static let gutter: CGFloat = 40
        static let hour: CGFloat = 56
        /// 整點的字靠右、離線多遠，往上提多少（字的中間對齊那條線）
        static let labelInset: CGFloat = 6
        static let labelLift: CGFloat = 6
        static let labelShrink: CGFloat = 0.5
        /// 上面日期的圓：今天主色實心
        static let headCircle = Space.xl
        /// 一顆再短也至少這麼高：放得下一行字（上緣留白＋一行＋方塊之間的縫）
        static let blockMin: CGFloat = 24
        static let blockGap: CGFloat = 1
        /// 現在那條線與左端的圓點
        static let nowLine: CGFloat = 2
        static let nowDot: CGFloat = 10
    }

    /// 左上選單滑出來的側邊欄（照蒜日子 CalendarScreen 的 sideMenu）。
    enum RackMenu {
        static let width: CGFloat = 288
        static let logo: CGFloat = 40
        static let row = Shape.row
        static let iconColumn = Space.xl
        /// 檢視的小圖示：一個框裡分幾欄幾列，就是那種檢視一次排的樣子
        static let iconWidth: CGFloat = 24
        static let iconHeight: CGFloat = 18
        static let iconLine: CGFloat = 2
        static let iconRadius: CGFloat = 4
        /// 暗幕多深（Colors.shadow 的幾成）
        static let scrim = 0.3
        /// 往左拉這麼遠就收起來；手指橫向動多遠才開始跟著移
        static let swipeClose: CGFloat = 60
        static let dragStart: CGFloat = 10
    }
}
