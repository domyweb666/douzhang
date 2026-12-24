import SwiftUI

/// 紀錄頁（天、週、月、分析）換成像素介面之後自己的尺寸（介面改版 DD7）。
/// 數字照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 mkRecord、mkDay、mkMonth）。
/// 月曆、時間軸原本的格子大小照舊在 TokensRack.swift：這一輪只換每一格裡面的長相，列多高的算法不動。
extension Tokens {
    enum PixelRack {
        // MARK: 點陣數字

        /// 最小的那一階，一格 1 點：時間軸左邊的整點、月曆每月第一天前面的「12/」
        static let digitTiny: CGFloat = 1
        /// 整點的數字往上提多少：數字的中間對齊那條線
        static let hourLift: CGFloat = 4
        /// 「12/」與後面的日期中間
        static let leadGap: CGFloat = 3
        /// 大數字與後面單位的字（「小時」「分」「趟」「份」）中間；單位的字
        static let figureGap: CGFloat = 3
        static let unitFont = Fonts.chipSmall

        // MARK: 面板、小圖示

        /// 面板裡面四邊留多少：加上線剛好是原本白卡的留白
        static let cardPad = Space.card - Pixel.unit
        /// 選單、‹ ›、收合的小圖示（8×8 格，一格 2 點）
        static let glyph: CGFloat = 16

        // MARK: 分析

        /// 每個標籤那一列前面的色塊（線裡面的邊長）
        static let tagSwatch: CGFloat = 12
        /// 占比那一條線裡面多高
        static let shareTall: CGFloat = 10
        /// 一週七根的長條最寬多寬；一個月一天一根細的，線細一階
        static let barWide: CGFloat = 30
        static let barLineThin: CGFloat = 1

        // MARK: 時間軸、當天清單

        /// 天檢視方塊左邊那一條標籤色多寬
        static let strip: CGFloat = 10
        /// 當天清單每列左邊的時刻欄（「01:31」一格 2 點）
        static let rowTime: CGFloat = 68
        /// 作廢：虛線框不填色，線跟小東西的線一樣粗
        static let voidDash = StrokeStyle(lineWidth: Pixel.unitSmall, dash: [6, 4])
    }
}
