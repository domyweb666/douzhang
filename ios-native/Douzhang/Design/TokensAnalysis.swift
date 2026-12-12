import SwiftUI

/// 分析頁重做的尺寸（.uiux/2026-12-13-改版比較/分析頁.html 的 A 版）。
/// 顏色不放這裡：圖一律黑灰實心、空心、斜線，用 Tokens.Colors；標籤色只畫在標著名字的條上。
extension Tokens {
    enum Analysis {
        /// 比較、時段、長度三種橫條的高與圓角
        static let bar: CGFloat = 14
        static let barRadius: CGFloat = 4
        /// 同一條裡一段一段的縫、長度條每一段的圓角
        static let seam: CGFloat = 2
        static let pieceRadius: CGFloat = 2
        /// 空心、斜線那一段的框線
        static let stroke: CGFloat = 1.5
        /// 斜線的間距與粗細
        static let hatchStep: CGFloat = 4
        static let hatchLine: CGFloat = 1.5
        /// 第 1 張：名字那排與橫條之間、兩條之間、上面留給「平常」那兩個字的高
        static let labelGap: CGFloat = 4
        static let rowGap: CGFloat = 6
        static let bandTop: CGFloat = 20
        static let bandRadius: CGFloat = 4
        /// 平常的範圍窄到幾乎是一條線時，至少畫這麼寬
        static let bandMin: CGFloat = 4
        /// 第 3 張：左邊時段名字、右邊幾顆的寬
        static let slotName: CGFloat = 76
        static let slotValue: CGFloat = 96
        /// 第 4 張：空心點的大小、點與點的縫、刻度那排的高
        static let dot: CGFloat = 11
        static let dotWide: CGFloat = 9
        static let dotGap: CGFloat = 2
        static let axisHeight: CGFloat = 18
        /// 刻度的字離兩邊至少這麼遠，才不會被切掉
        static let axisEdge: CGFloat = 12
        /// 圖例小方塊與它的圓角
        static let swatch: CGFloat = 12
        static let swatchRadius: CGFloat = 3
        /// 第 5 張、第 2 張每一列前面那顆番茄
        static let tomato: CGFloat = 24
        /// 「改長度」小膠囊的高
        static let chip: CGFloat = 32
    }
}
