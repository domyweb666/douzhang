import SwiftUI

/// 科技樹用到的兩個像素小圖示（8×8 格，照設計稿 gen.mjs 的 PIX）：回部落的箭頭、蓋好學會的勾。
/// 顏色跟著外面的 foregroundStyle 或 fill。大小只給 8 的整數倍，邊才不糊。
struct PixelTreeMark: Shape {
    enum Kind {
        case back, check
    }

    var kind: Kind

    /// 每一筆是 x、y、寬、高（格）。勾把同一列連著的格子合成一筆
    private var bars: [[Int]] {
        switch kind {
        case .back:
            [[4, 1, 1, 1], [3, 2, 2, 1], [2, 3, 3, 1], [3, 4, 2, 1], [4, 5, 1, 1]]
        case .check:
            [[6, 2, 1, 1], [5, 3, 2, 1], [1, 4, 2, 1], [4, 4, 2, 1], [2, 5, 3, 1], [3, 6, 1, 1]]
        }
    }

    func path(in rect: CGRect) -> Path {
        let cell = rect.width / CGFloat(Tokens.PixelHome.glyphGrid)
        var path = Path()
        for bar in bars where bar.count == 4 {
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

/// 蓋好、學會的那個勾：線色的小方塊，裡面一個紙色的勾。純裝飾（狀態另外有小字與讀屏的字）。
struct PixelTreeCheck: View {
    var body: some View {
        PixelTreeMark(kind: .check)
            .fill(Tokens.Pixel.parch)
            .frame(width: Tokens.PixelTree.mark, height: Tokens.PixelTree.mark)
            .background(Tokens.Pixel.line)
            .accessibilityHidden(true)
    }
}

/// 房子名字的小牌子：亮階的紙、細線的像素框。疊在方塊下緣（或離方塊一點），比方塊寬也沒關係。
/// 字跟著系統字級放大，牌子跟著長高；太長就縮字，不超過左右兩顆方塊中間的空。
struct PixelTreePlate: View {
    var name: String
    /// 更後面的：字淡一階
    var isDim = false
    @ScaledMetric(relativeTo: .caption) private var tall = Tokens.PixelTree.plateTall

    var body: some View {
        Text(name)
            .font(Tokens.PixelTree.plateFont)
            .foregroundStyle(isDim ? Tokens.Pixel.dimLabel : Tokens.Pixel.ink)
            .lineLimit(1)
            .minimumScaleFactor(Tokens.TreePage.nameShrink)
            .padding(.horizontal, Tokens.PixelTree.platePad)
            .frame(minHeight: tall)
            .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
            .frame(width: Tokens.PixelTree.plateMost)
    }

    /// 牌子在方塊下面多出來多高。plate 是線裡面的高度（跟著字級放大過的）
    static func hang(plate: CGFloat) -> CGFloat {
        plate + Tokens.Pixel.unitSmall * 2 - Tokens.PixelTree.plateLap
    }
}
