import CoreGraphics

/// 小旗（UI/FlagView.swift）與那天的一串三角旗（UI/DayReceipt.swift）的數字。
extension Tokens {
    enum Flag {
        /// 框至少這麼大才用細的那張（24 格）；再小一格不到兩個點，改用 12 格的
        static let largeFrom: CGFloat = 64
        /// 旗桿：鎖定畫面卡片用，跟像素圖的淺木色（TribeArt.palette 的 b）同一個
        static let pole = RGB(hex: 0xB5824F)
        /// 一串旗的每一片，底下的缺口往上切幾成高
        static let notch: CGFloat = 0.35
    }
}
