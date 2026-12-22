import UIKit

/// 出門探險畫面自己的尺寸：出門膠囊與半頁、見聞卡、提問、見聞錄。場景裡的（人影、擺出來的那排）在 TokensTribeTrip.swift。
/// 小圖都是 6 的倍數：一格對到整數個螢幕像素（PixelTripIcon 一邊 18 格）。
extension Tokens {
    enum TripPage {
        /// 出門膠囊前面的地點小圖
        static let capsuleIcon: CGFloat = 24
        /// 出門半頁的地點、提問的村民、見聞錄的格子
        static let icon: CGFloat = 48
        /// 見聞卡的圖
        static let cardIcon: CGFloat = 72
        /// 點擺出來的東西開的半頁
        static let largeIcon: CGFloat = 108
        /// 見聞錄一格最少多寬（跟著字級放大）、名字最多幾行
        static let cell: CGFloat = 72
        static let cellLines = 3
        /// 選中的那一塊外框多粗
        static let pickLine: CGFloat = 2
        /// 擺了東西時，天空的底再往下讓幾格
        static let shelfRows = 12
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
}
