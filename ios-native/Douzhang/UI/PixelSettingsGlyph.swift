import SwiftUI

/// 設定那幾頁多的小圖示（8×8 格）：勾、鎖照設計稿（gen.mjs 的 PIX）原樣搬；
/// 往外開的箭頭稿子沒有，自己照同一種畫法補一個（跳出 app 的列尾用）。
/// 顏色跟著外面的 foregroundStyle。大小只給 8 的整數倍，邊才不糊。
struct PixelSettingsGlyph: Shape {
    enum Kind {
        /// 選中的那一個、完整版五樣前面；要完整版才有的；跳出 app（瀏覽器、App Store、系統設定）
        case check, lock, outward
    }

    var kind: Kind

    /// 勾筆畫多，拆兩行寫：左邊往下那一撇、右邊往上那一撇（各兩格粗）
    private static let checkDown = [[1, 4, 1, 1], [2, 5, 1, 1], [3, 6, 1, 1]]
    private static let checkDownThick = [[2, 4, 1, 1], [3, 5, 1, 1]]
    private static let checkUp = [[4, 5, 1, 1], [5, 4, 1, 1], [6, 3, 1, 1]]
    private static let checkUpThick = [[4, 4, 1, 1], [5, 3, 1, 1], [6, 2, 1, 1]]
    /// 往外的箭頭：右上角一個直角，一條斜線往左下
    private static let outCorner = [[3, 1, 4, 1], [6, 2, 1, 3]]
    private static let outStem = [[5, 2, 1, 1], [4, 3, 1, 1], [3, 4, 1, 1], [2, 5, 1, 1]]

    /// 每一筆是 x、y、寬、高（格）
    private var bars: [[Int]] {
        switch kind {
        case .check:
            PixelSettingsGlyph.checkDown + PixelSettingsGlyph.checkDownThick
                + PixelSettingsGlyph.checkUp + PixelSettingsGlyph.checkUpThick
        case .lock:
            [[3, 1, 2, 1], [2, 2, 1, 2], [5, 2, 1, 2], [1, 4, 6, 3]]
        case .outward:
            PixelSettingsGlyph.outCorner + PixelSettingsGlyph.outStem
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
struct PixelSettingsGlyphView: View {
    var kind: PixelSettingsGlyph.Kind
    var size = Tokens.PixelSettings.glyph

    var body: some View {
        PixelSettingsGlyph(kind: kind)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
