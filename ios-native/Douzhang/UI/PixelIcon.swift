import SwiftUI

/// 單一樣東西的小圖：半頁的選單、蓋好的那一頁用（PixelRise 疊兩張）。built 是 false 時畫成淡灰的剪影。
/// 圖在 size 見方裡置中，一格對到整數個螢幕像素。純裝飾，讀屏略過（旁邊有字）。
struct PixelIcon: View {
    var god: TribeGod
    /// 0 是小東西；1 起是那條線的第幾棟
    var tier: Int
    var color: TomatoColor
    var built: Bool
    var size: CGFloat
    /// 樹頁還沒開的：灰階退淡，不是剪影
    var faded = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sprite = PixelArt.thing(god, tier: tier)
        let dark = colorScheme == .dark
        let inks = tones(dark: dark)
        let scale = displayScale
        Canvas { context, canvasSize in
            let spot = PixelIcon.spot(sprite, size: canvasSize, displayScale: scale)
            PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func tones(dark: Bool) -> PixelInks {
        if faded {
            return .faded(color, dark: dark)
        }
        return built ? .building(color, dark: dark) : .ghost(dark: dark)
    }

    /// 圖放在這麼大的方塊正中間，左上角在哪、一格多大（螢幕像素）
    static func spot(_ sprite: PixelSprite, size: CGSize, displayScale: CGFloat) -> PixelSpot {
        let widthPx = Int(size.width * displayScale)
        let heightPx = Int(size.height * displayScale)
        // 一格照最寬、最高的那張算：每一樣東西一格都一樣大，最高的那一棟也不會被切
        let most = max(Tokens.TribeArt.spriteWide, Tokens.TribeArt.spriteTall)
        let unit = max(1, min(widthPx, heightPx) / max(1, most))
        return PixelSpot(
            x: (widthPx - sprite.width * unit) / 2,
            y: (heightPx - sprite.height * unit) / 2,
            unit: unit
        )
    }
}
