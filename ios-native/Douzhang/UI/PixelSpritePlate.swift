import SwiftUI

/// 一張像素圖照一格幾點畫，多大就佔多大（PixelIcon 是放進固定大小的方塊）。
/// flat 有值＝整張塗同一個顏色（字母）；沒有就照場景的色盤。
struct PixelSpritePlate: View {
    var sprite: PixelSprite
    var cell: CGFloat
    var flat: Color?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let side = PixelDigitMath.snapped(cell, scale: displayScale)
        let inks = PixelInks.scene(dark: colorScheme == .dark)
        Canvas { context, _ in
            for run in sprite.runs {
                guard let color = flat ?? inks.color(run.key) else { continue }
                let rect = CGRect(
                    x: CGFloat(run.col) * side,
                    y: CGFloat(run.row) * side,
                    width: CGFloat(run.length) * side,
                    height: side
                )
                context.fill(Path(rect), with: .color(color))
            }
        }
        .frame(width: CGFloat(sprite.width) * side, height: CGFloat(sprite.height) * side)
        .accessibilityHidden(true)
    }
}
