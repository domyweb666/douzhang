import SwiftUI

private typealias Art = Tokens.TribeArt

/// 場景最底下那幾筆：天空 → 太陽與雲 → 地面。照這個順序畫，
/// 計時中還沒升上來的太陽才會被地面蓋住。平常（dawn 是 1）畫出來跟一次畫完天地一樣。
extension PixelFieldPainter {
    /// 地平線在第幾點
    private var horizon: CGFloat {
        CGFloat(grid.horizonPx) / grid.scale
    }

    /// 清晨色照進度變到平常色；進度是 1 的時候就是平常色本身
    private func tint(_ early: TintPair, _ usual: TintPair) -> Color {
        PixelDawn.tone(early.rgb(dark: dark), usual.rgb(dark: dark), share: dawn).color
    }

    /// 天空、地平線上方那條淡色
    func drawHeaven(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        let look = Art.look(era)
        let wide = size.width
        let haze = min(horizon, CGFloat(Art.hazeRows) * stage.cell)
        let above = CGRect(x: 0, y: 0, width: wide, height: horizon)
        let band = CGRect(x: 0, y: horizon - haze, width: wide, height: haze)
        context.fill(Path(above), with: .color(tint(look.dawnSky, look.sky)))
        context.fill(Path(band), with: .color(tint(look.dawnHaze, look.haze)))
    }

    /// 太陽與雲：貼著地平線，再上面留給時間與按鈕的字。計時中太陽從地平線下面升上來，雲不動
    func drawSky(_ context: inout GraphicsContext, stage: PixelStage) {
        let sun = PixelArtScenery.sun
        let lift = PixelDawn.sunLift(dawn, sunHeight: sun.height)
        stage.stamp(
            sun,
            &context,
            col: grid.col(Art.sunShare, width: sun.width),
            foot: grid.horizonPx - lift * grid.unit
        )
        let cloud = PixelArtScenery.cloud
        let foot = grid.horizonPx - Art.cloudLift * grid.unit
        for share in PixelArtScenery.decor(era).clouds {
            stage.stamp(cloud, &context, col: grid.col(share, width: cloud.width), foot: foot)
        }
    }

    /// 地面、地面最上緣、地上的小點
    func drawEarth(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        let look = Art.look(era)
        let wide = size.width
        let below = CGRect(x: 0, y: horizon, width: wide, height: max(0, size.height - horizon))
        let edge = CGRect(x: 0, y: horizon, width: wide, height: stage.cell)
        context.fill(Path(below), with: .color(look.ground.rgb(dark: dark).color))
        context.fill(Path(edge), with: .color(look.ridge.rgb(dark: dark).color))
        let dots = specks(stage: stage, width: look.speckWidth)
        context.fill(dots, with: .color(look.speck.rgb(dark: dark).color))
    }

    /// 地上的小點：位置照格子算，每次都一樣，不用亂數
    private func specks(stage: PixelStage, width: Int) -> Path {
        var path = Path()
        let cell = stage.cell
        let rows = (grid.heightPx - grid.horizonPx) / grid.unit
        let last = grid.cols - width
        for row in stride(from: Art.speckStep, to: rows, by: Art.speckStep) {
            for col in 0 ..< max(0, last) where (col * 7 + row * 13) % Art.speckEvery == 0 {
                path.addRect(CGRect(
                    x: CGFloat(col) * cell,
                    y: horizon + CGFloat(row) * cell,
                    width: CGFloat(width) * cell,
                    height: cell
                ))
            }
        }
        return path
    }
}
