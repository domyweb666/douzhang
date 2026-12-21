import CoreGraphics

/// 村子頁（遊戲層「神之意志」）自己的尺寸。顏色、字級、間距、圓角照舊用 Tokens 其他代號；
/// 像素圖的色盤與格數在 TokensTribeArt.swift。
extension Tokens {
    enum TribePage {
        /// 待機與休息畫面右上角進村子那顆小圓鈕（最小點擊範圍那麼大）
        static let door = Tokens.Shape.tapMin
        /// 「正在蓋」與休息畫面那張卡上的小圖多大：16 格的圖，三倍螢幕上一格剛好 9 個像素
        static let icon: CGFloat = 48
        /// 點「正在蓋」看到的大圖，小圖的兩倍
        static let iconLarge = icon * 2
        /// 進度條多粗
        static let bar: CGFloat = 8
        /// 進休息不到這麼久（毫秒）才演房子長高；從別頁回來不重演
        static let riseWindowMs = 3000.0
        /// 「發生過的事」左邊日期那一欄多寬（跟著字級放大）
        static let dateColumn: CGFloat = 68
    }
}
