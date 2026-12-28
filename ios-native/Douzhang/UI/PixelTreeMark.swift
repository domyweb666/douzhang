import SwiftUI

/// 樹頁回部落的箭頭（8×8 格，照設計稿 gen.mjs 的 PIX）。
/// 顏色跟著外面的 foregroundStyle 或 fill。大小只給 8 的整數倍，邊才不糊。
struct PixelTreeMark: Shape {
    /// 每一筆是 x、y、寬、高（格）
    private static let bars = [
        [4, 1, 1, 1], [3, 2, 2, 1], [2, 3, 3, 1], [3, 4, 2, 1], [4, 5, 1, 1],
    ]

    func path(in rect: CGRect) -> Path {
        let cell = rect.width / CGFloat(Tokens.PixelHome.glyphGrid)
        var path = Path()
        for bar in PixelTreeMark.bars {
            path.addRect(CGRect(
                x: rect.minX + CGFloat(bar[0]) * cell,
                y: rect.minY + CGFloat(bar[1]) * cell,
                width: CGFloat(bar[2]) * cell,
                height: CGFloat(bar[3]) * cell
            ))
        }
        return path
    }
}
