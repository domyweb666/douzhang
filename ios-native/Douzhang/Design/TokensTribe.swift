import CoreGraphics

/// 部落頁（遊戲層「神之意志」）自己的尺寸。顏色、字級、間距、圓角照舊用 Tokens 其他代號；
/// 像素圖的色盤與格數在 TokensTribeArt.swift。
extension Tokens {
    enum TribePage {
        /// 待機與休息畫面右上角進部落那顆小圓鈕（最小點擊範圍那麼大）
        static let door = Tokens.Shape.tapMin
        /// 每條線上一棟小圖多大：16 格的圖，三倍螢幕上一格剛好 9 個像素
        static let icon: CGFloat = 48
        /// 部落史左邊日期那一欄多寬（跟著字級放大）
        static let dateColumn: CGFloat = 68
    }
}
