import SwiftUI

/// 蓋到一半的一棟（半頁「蓋到一半」用）：由下往上蓋到 share（0 到 1），還沒蓋到的是淡灰剪影。
/// 高度對到整列像素。share 帶著動畫變，房子就長高。純裝飾，讀屏略過（旁邊有字）。
struct PixelRise: View {
    var god: TribeGod
    var tier: Int
    var color: TomatoColor
    var share: Double
    var size: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        icon(built: false)
            .overlay {
                icon(built: true).mask(alignment: .bottom) {
                    Rectangle().frame(height: raised)
                }
            }
    }

    private func icon(built: Bool) -> some View {
        PixelIcon(god: god, tier: tier, color: color, built: built, size: size)
    }

    /// 從方塊底邊算起露出多高：圖下面的留白加上蓋好的那幾列
    private var raised: CGFloat {
        let sprite = PixelArt.thing(god, tier: tier)
        let rows = sprite.rowsUp(share)
        guard rows > 0 else { return 0 }
        let spot = PixelIcon.spot(
            sprite,
            size: CGSize(width: size, height: size),
            displayScale: displayScale
        )
        let top = spot.y + (sprite.height - rows) * spot.unit
        return size - CGFloat(top) / displayScale
    }
}

extension PixelSprite {
    /// 蓋到幾成要畫最下面幾列：動工了至少一列，沒蓋滿至少留一列。
    func rowsUp(_ share: Double) -> Int {
        guard share > 0, height > 1 else { return 0 }
        guard share < 1 else { return height }
        return min(max(Int((share * Double(height)).rounded()), 1), height - 1)
    }

    /// 只留最下面蓋好的那幾列。
    func lower(_ share: Double) -> PixelSprite {
        share >= 1 ? self : PixelSprite(Array(rows.suffix(rowsUp(share))))
    }
}

/// 營火的小圖：第一顆番茄收下時，休息畫面那張卡用。
struct PixelFire: View {
    var size: CGFloat

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sprite = PixelArtScenery.campfire
        let inks = PixelInks.scene(dark: colorScheme == .dark)
        let scale = displayScale
        Canvas { context, canvasSize in
            let spot = PixelIcon.spot(sprite, size: canvasSize, displayScale: scale)
            PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
