import SwiftUI
import UIKit

/// 村民出門畫面自己的尺寸：見聞卡、提問、東西那頁、湊東西。計時中的人影在 TokensTribeTrip.swift，
/// 地圖一格多大在 TokensLand.swift。小圖都是 6 的倍數：一格對到整數個螢幕像素（PixelTripIcon 一邊 18 格）。
extension Tokens {
    enum TripPage {
        /// 提問的村民、東西那頁的格子
        static let icon: CGFloat = 48
        /// 見聞卡、湊出來的那一樣
        static let cardIcon: CGFloat = 72
        /// 東西那頁一格最少多寬（跟著字級放大）、名字最多幾行
        static let cell: CGFloat = 72
        static let cellLines = 3
        /// 選中的那一塊外框多粗
        static let pickLine: CGFloat = 2
        /// 用完的、湊過沒成的淡到幾成
        static let faded = 0.4
        /// 湊東西的兩個空格最少多高、空的那圈虛線
        static let slotTall: CGFloat = 96
        static let slotLine = StrokeStyle(lineWidth: pickLine, dash: [6, 4])
        /// 沒湊成時兩個空格左右晃：一下晃多遠、來回幾次
        static let shakeReach: CGFloat = 6
        static let shakeTimes: CGFloat = 2
        /// 休息畫面的環小到這樣就不畫，只留時間
        static let ringLeast: CGFloat = 60
        /// 環下面的時間（Fonts.clockRing）：字級、最多放大幾倍、一行多高是字級的幾倍
        private static let clockSize: CGFloat = 56
        private static let clockCap: CGFloat = 1.4
        private static let clockRow: CGFloat = 1.2

        /// 休息的時間那一行多高：環與見聞卡都要先讓給它
        static var clockLine: CGFloat {
            let scaled = UIFontMetrics.default.scaledValue(for: clockSize)
            return min(scaled, clockSize * clockCap) * clockRow
        }

        /// 中間那塊最少留多高：放得下時間
        static var clockRoom: CGFloat {
            clockLine + Tokens.Space.m
        }
    }

    /// 迷霧地圖的版面：待機那頁、整張那頁、見聞卡上面那一條。
    enum LandPage {
        /// 停在的那格往下讓多少：上面有狀態列與兩顆膠囊
        static let mapDrop: CGFloat = 48
        /// 底板再高，地圖最少露出幾排
        static let rowsLeast: CGFloat = 3
        /// 整張那頁外圍至少多畫幾格過不去的雲
        static let rim = 3
        /// 拖動、滑行時會動的那層停著；多久看一次停下來了沒（秒）
        static let settleBeat = 0.15
        /// 見聞卡上面那一條多高：上下各露出一格
        static let strip: CGFloat = 144
        /// 霧散開：先停一下、散幾秒、分成幾階、一秒重畫幾次
        static let veilWait = 0.25
        static let veilTime = 0.8
        static let veilSteps = 16.0
        static let veilBeat = 1.0 / 30
        /// 畫面最上面墊一層底色往下淡掉：狀態列的字壓在深色的霧上會看不到
        static let topFade: CGFloat = 96
        /// 底板那句狀態留幾行高（一行的也留，換句子時地圖不會跳）
        static let statusLines = 2
        /// 收下後最上面那句話往下讓：不壓到右上兩顆膠囊
        static let toastDrop = Space.m + Shape.tapMin * 2 + Space.s
    }
}

extension Tokens.Fonts {
    /// 待機底板上的大時間：系統的大標題級，預設 34 點，跟著字級放大
    static let clockDock = Font.system(.largeTitle).weight(.bold).monospacedDigit()
}
