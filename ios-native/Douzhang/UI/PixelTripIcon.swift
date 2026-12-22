import SwiftUI

/// 發現、紀念物、地點的小圖。known 是 false 時畫成淡灰的剪影（還沒看過的）。
/// 圖在 size 見方裡置中，一格對到整數個螢幕像素。純裝飾，讀屏略過（旁邊有字）。
struct PixelTripIcon: View {
    var sprite: PixelSprite
    var known = true
    var size: CGFloat

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let dark = colorScheme == .dark
        let inks = known ? PixelInks.scene(dark: dark) : PixelInks.ghost(dark: dark)
        let scale = displayScale
        let picture = sprite
        Canvas { context, canvasSize in
            let spot = PixelTripIcon.spot(picture, size: canvasSize, displayScale: scale)
            PixelPainter.draw(picture, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// 圖放在方塊正中間，左上角在哪、一格多大（螢幕像素）。
    /// 每一張一格都一樣大：小雞才不會跟大鳥巢一樣大
    static func spot(_ sprite: PixelSprite, size: CGSize, displayScale: CGFloat) -> PixelSpot {
        let dense = PixelFieldLayout.density(displayScale)
        let widthPx = PixelFieldLayout.pixels(size.width, scale: dense)
        let heightPx = PixelFieldLayout.pixels(size.height, scale: dense)
        let unit = max(1, min(widthPx, heightPx) / Tokens.TribeArt.tripIconSide)
        return PixelSpot(
            x: (widthPx - sprite.width * unit) / 2,
            y: (heightPx - sprite.height * unit) / 2,
            unit: unit
        )
    }
}
