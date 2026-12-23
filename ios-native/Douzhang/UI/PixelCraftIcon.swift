import SwiftUI

/// 新建築的小圖（卡片與清單）。known 是 false 時畫成淡灰的剪影。
struct PixelCraftIcon: View {
    var kind: CraftKind
    var known = true
    var size: CGFloat

    var body: some View {
        PixelThingIcon(sprite: PixelArt.craft(kind), known: known, size: size)
    }
}

/// 客人留下的東西的小圖。who 是第幾種客人（0 起）
struct PixelGoodyIcon: View {
    var who: Int
    var known = true
    var size: CGFloat

    var body: some View {
        PixelThingIcon(sprite: PixelArt.goody(who), known: known, size: size)
    }
}

/// 據點的小圖：0 帳篷、1 草屋、2 石頭屋
struct PixelCampIcon: View {
    var level: Int
    var known = true
    var size: CGFloat

    var body: some View {
        PixelThingIcon(sprite: PixelArt.camp(level: level), known: known, size: size)
    }
}

/// 上面三種共用。跟 PixelTripIcon 一樣置中、一格對到整數個螢幕像素，
/// 差在一格照最高的房子（20 格）算：用 PixelTripIcon 的 18 格，鼓樓與高台會被切掉。
/// 純裝飾，讀屏略過（旁邊有字）。
struct PixelThingIcon: View {
    var sprite: PixelSprite
    var known = true
    var size: CGFloat

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let dark = colorScheme == .dark
        let inks = known ? PixelInks.scene(dark: dark) : PixelInks.ghost(dark: dark)
        let scale = PixelFieldLayout.density(displayScale)
        let picture = sprite
        Canvas { context, canvasSize in
            let spot = PixelThingIcon.spot(picture, size: canvasSize, displayScale: scale)
            PixelPainter.draw(picture, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// 圖放在方塊正中間，左上角在哪、一格多大（螢幕像素）
    static func spot(_ sprite: PixelSprite, size: CGSize, displayScale: CGFloat) -> PixelSpot {
        let dense = PixelFieldLayout.density(displayScale)
        let widthPx = PixelFieldLayout.pixels(size.width, scale: dense)
        let heightPx = PixelFieldLayout.pixels(size.height, scale: dense)
        let unit = max(1, min(widthPx, heightPx) / Tokens.TribeArt.spriteTall)
        return PixelSpot(
            x: (widthPx - sprite.width * unit) / 2,
            y: (heightPx - sprite.height * unit) / 2,
            unit: unit
        )
    }
}
