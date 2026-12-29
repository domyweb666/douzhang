import SwiftUI

/// 像素介面的小圖示：8×8 格上的幾個長方形，照設計稿（gen.mjs 的 PIX）原樣搬。
/// 顏色跟著外面的 foregroundStyle。大小只給 8 的整數倍（Tokens.PixelHome.glyph、glyphSmall），邊才不糊。
struct PixelGlyph: Shape {
    enum Kind {
        /// 背景音、記一筆與改在做什麼、結束、科技樹、改長度的上下、往下一頁
        case note, pencil, stop, tree, upward, downward, forward
        /// 設定的齒輪（地窖右上那塊牌子；12-28 從袋子換的，中間兩格的洞）
        case gear
    }

    var kind: Kind

    /// 科技樹那個圖筆畫多，拆兩行寫：上面的幹與橫槓、下面兩邊的枝與方塊
    private static let treeTop = [[3, 0, 2, 2], [3, 2, 1, 2], [1, 4, 6, 1], [1, 4, 1, 2]]
    private static let treeFoot = [[6, 4, 1, 2], [0, 6, 3, 2], [5, 6, 3, 2]]

    /// 齒輪：上下的齒與輪、左右的齒
    private static let gearRim = [[3, 0, 2, 1], [1, 1, 6, 2], [1, 5, 6, 2], [3, 7, 2, 1]]
    private static let gearSides = [[0, 3, 3, 2], [5, 3, 3, 2]]

    /// 每一筆是 x、y、寬、高（格）
    private var bars: [[Int]] {
        switch kind {
        case .note:
            [[3, 1, 4, 1], [3, 1, 1, 5], [6, 1, 1, 4], [1, 5, 3, 2], [4, 4, 3, 2]]
        case .pencil:
            [[5, 1, 2, 1], [4, 2, 3, 1], [3, 3, 3, 1], [2, 4, 3, 1], [1, 5, 3, 1], [1, 6, 2, 1]]
        case .stop:
            [[2, 2, 4, 4]]
        case .tree:
            PixelGlyph.treeTop + PixelGlyph.treeFoot
        case .upward:
            [[3, 2, 2, 1], [2, 3, 4, 1], [1, 4, 6, 1]]
        case .downward:
            [[1, 3, 6, 1], [2, 4, 4, 1], [3, 5, 2, 1]]
        case .forward:
            [[3, 1, 1, 1], [3, 2, 2, 1], [3, 3, 3, 1], [3, 4, 2, 1], [3, 5, 1, 1]]
        case .gear:
            PixelGlyph.gearRim + PixelGlyph.gearSides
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

/// 定好大小的小圖示。純裝飾，讀屏略過（旁邊有字，或外面的按鈕自己有名字）。
struct PixelGlyphView: View {
    var kind: PixelGlyph.Kind
    var size = Tokens.PixelHome.glyph

    var body: some View {
        PixelGlyph(kind: kind)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// 像素框的牌子：首頁最上面那一排（時代、科技樹、計時中的標籤與聚焦）。中階羊皮紙、沒有凸起。
/// 有 action 就是按鈕（按下變淡）；沒有就只是標示。字跟著系統字級放大，牌子跟著長高。
struct PixelPlate<Label: View>: View {
    var action: (() -> Void)?
    @ViewBuilder var label: Label

    var body: some View {
        if let action {
            Button(action: action) { face }.buttonStyle(FadeStyle())
        } else {
            face
        }
    }

    private var face: some View {
        HStack(spacing: Tokens.Layout.item) { label }
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.ink)
            .lineLimit(1)
            .padding(.horizontal, Tokens.PixelHome.platePad)
            .padding(.vertical, Tokens.Layout.item)
            .frame(minHeight: Tokens.PixelHome.plateTall)
            .pixelFrame(fill: Tokens.Pixel.parch)
            .contentShape(Rectangle())
    }
}
