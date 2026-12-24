import SwiftUI

/// 點陣數字怎麼排，都是純函式（PixelDigitTests 逐條查）。幾乘幾從 PixelDigitArt 讀，這裡不寫死。
enum PixelDigitMath {
    /// 這串字拼成一張圖：認得的字照順序排，字與字中間空 gap 格；不認得的字跳過不畫、不佔位子。
    /// 每個字佔它自己的寬度（冒號比數字窄）。
    static func sprite(_ text: String, gap: Int = Tokens.Pixel.digitGap) -> PixelSprite {
        let found = text.compactMap { PixelDigitArt.glyphs[$0] }
        let tall = found.map(\.count).max() ?? 0
        let space = String(repeating: String(Tokens.TribeArt.clearKey), count: max(0, gap))
        let rows = (0 ..< tall).map { row in
            found.map { $0.indices.contains(row) ? $0[row] : "" }.joined(separator: space)
        }
        return PixelSprite(rows)
    }

    /// 整串多大（點）。cell 是一格的邊長
    static func size(_ text: String, cell: CGFloat) -> CGSize {
        let art = sprite(text)
        return CGSize(width: CGFloat(art.width) * cell, height: CGFloat(art.height) * cell)
    }

    /// 一格對到整數個螢幕像素（最少一個）：格與格中間才不會有縫，邊也不糊
    static func snapped(_ cell: CGFloat, scale: CGFloat) -> CGFloat {
        guard scale > 0 else { return cell }
        return max(1, (cell * scale).rounded()) / scale
    }
}

/// 整串數字的輪廓，一次畫完：同一列連著的格子合成一個長方形，不是一格一個 View。
struct PixelDigitsShape: Shape {
    var sprite: PixelSprite
    var cell: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for run in sprite.runs {
            let bar = CGRect(
                x: rect.minX + CGFloat(run.col) * cell,
                y: rect.minY + CGFloat(run.row) * cell,
                width: CGFloat(run.length) * cell,
                height: cell
            )
            path.addRect(bar)
        }
        return path
    }
}

/// 用方塊畫的點陣數字：0 到 9、冒號、加號、斜線、百分比。數字一樣寬，換值不會左右晃；冒號比較窄。
/// 多大由 cell（一格幾點）決定，不跟系統字級放大；要放大由呼叫的人換 cell。句子裡的數字照舊用系統字。
/// 整串當成一個讀屏元件：念 spoken，沒給就念原字串。
struct PixelDigits: View {
    var text: String
    var cell = Tokens.Pixel.digitSmall
    var color = Tokens.Pixel.ink
    var spoken: String?

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sprite = PixelDigitMath.sprite(text)
        let side = PixelDigitMath.snapped(cell, scale: displayScale)
        PixelDigitsShape(sprite: sprite, cell: side)
            .fill(color)
            .frame(width: CGFloat(sprite.width) * side, height: CGFloat(sprite.height) * side)
            .accessibilityElement()
            .accessibilityLabel(spoken ?? text)
            .accessibilityAddTraits(.isStaticText)
    }
}
