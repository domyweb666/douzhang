import SwiftUI

/// 紀錄頁多的小圖示（8×8 格）：往左、往右照設計稿（gen.mjs 的 PIX）原樣搬；
/// 選單、收合、長條圖稿子沒有，自己照同一種畫法補。
/// 顏色跟著外面的 foregroundStyle。大小只給 8 的整數倍，邊才不糊。
struct PixelRackGlyph: Shape {
    enum Kind {
        /// 左上的選單、上一段、下一段、收合、選單裡的「分析」
        case menu, back, forth, close, bars
    }

    var kind: Kind

    /// 叉叉筆畫多，拆兩行寫：左上到右下、右上到左下（中間那一格共用）
    private static let crossDown = [
        [1, 1, 1, 1], [2, 2, 1, 1], [3, 3, 1, 1], [4, 4, 1, 1], [5, 5, 1, 1],
    ]
    private static let crossUp = [[5, 1, 1, 1], [4, 2, 1, 1], [2, 4, 1, 1], [1, 5, 1, 1]]

    /// 每一筆是 x、y、寬、高（格）
    private var strokes: [[Int]] {
        switch kind {
        case .menu:
            [[1, 1, 6, 1], [1, 3, 6, 1], [1, 5, 6, 1]]
        case .back:
            [[4, 1, 1, 1], [3, 2, 2, 1], [2, 3, 3, 1], [3, 4, 2, 1], [4, 5, 1, 1]]
        case .forth:
            [[3, 1, 1, 1], [3, 2, 2, 1], [3, 3, 3, 1], [3, 4, 2, 1], [3, 5, 1, 1]]
        case .close:
            PixelRackGlyph.crossDown + PixelRackGlyph.crossUp
        case .bars:
            [[0, 4, 2, 3], [3, 1, 2, 6], [6, 3, 2, 4]]
        }
    }

    func path(in rect: CGRect) -> Path {
        let cell = rect.width / CGFloat(Tokens.PixelHome.glyphGrid)
        var path = Path()
        for stroke in strokes where stroke.count == 4 {
            path.addRect(CGRect(
                x: rect.minX + CGFloat(stroke[0]) * cell,
                y: rect.minY + CGFloat(stroke[1]) * cell,
                width: CGFloat(stroke[2]) * cell,
                height: CGFloat(stroke[3]) * cell
            ))
        }
        return path
    }
}

/// 只有小圖示的按鈕：至少 44 點見方，按下變淡（跟首頁的牌子同一種回饋，手指一碰就到）。
/// framed 是亮階羊皮紙的像素框（左上的選單）；沒有框的是 ‹ ›、收合。
struct PixelRackIconButton: View {
    var kind: PixelRackGlyph.Kind
    var a11yLabel: String
    var framed = false
    var action: () -> Void

    var body: some View {
        let side = Tokens.Shape.tapMin
        Button(action: action) {
            PixelRackGlyph(kind: kind)
                .fill(framed ? Tokens.Pixel.ink : Tokens.Pixel.inkSub)
                .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                .frame(width: side, height: side)
                .background {
                    if framed {
                        PixelFrame(fill: Tokens.Pixel.parchHi)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(a11yLabel)
    }
}
