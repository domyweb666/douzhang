import SwiftUI

private typealias Art = Tokens.TribeArt

/// 場景最底下那幾筆：天空 → 太陽與雲（天空那一張）→ 地面（疊在上面那一張）。照這個順序畫，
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

    /// 場景最上緣與最下緣的顏色：整個場景挪動時外面補的那兩條用（PixelShake）
    var skyTone: Color {
        let look = Art.look(era)
        return tint(look.dawnSky, look.sky)
    }

    var groundTone: Color {
        Art.look(era).ground.rgb(dark: dark).color
    }

    /// 天空、地平線上方那條淡色。tones 有值＝天色正在變（按開始），用給的兩個顏色
    func drawHeaven(
        _ context: inout GraphicsContext,
        size: CGSize,
        stage: PixelStage,
        tones: (sky: Color, haze: Color)? = nil
    ) {
        let look = Art.look(era)
        let wide = size.width
        let tall = min(horizon, CGFloat(Art.hazeRows) * stage.cell)
        let above = CGRect(x: 0, y: 0, width: wide, height: horizon)
        let band = CGRect(x: 0, y: horizon - tall, width: wide, height: tall)
        let haze = tones?.haze ?? tint(look.dawnHaze, look.haze)
        context.fill(Path(above), with: .color(tones?.sky ?? skyTone))
        context.fill(Path(band), with: .color(haze))
    }

    /// 太陽與雲：貼著地平線，再上面留給時間與按鈕的字。雲不動。
    /// 首頁三態的字排到地平線附近（介面改版 DD2），所以另外擺：
    /// 計時中太陽沿弧線走，停在走到的那一格，不畫雲（會蓋到弧線與大時間）；
    /// 待機與休息的太陽在大時間右邊、雲在左邊
    func drawSky(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        if let arc {
            drawArc(arc, &context, size: size, stage: stage)
            return
        }
        if let clockFoot {
            stage.stamp(
                PixelArtScenery.sun,
                &context,
                at: restSun(clockFoot),
                inks: stage.inks
            )
            drawCloud(clockFoot, &context, stage: stage)
            return
        }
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

    /// 收下之後從弧線接到大時間旁邊：弧線從左邊收掉，太陽從終點升上去，雲淡入。
    /// 太陽的位置對到螢幕像素；past 是收下之後第幾秒
    func drawTurn(
        _ arc: PixelSunArc,
        past: Double,
        _ context: inout GraphicsContext,
        size: CGSize,
        stage: PixelStage
    ) {
        guard let clockFoot else { return }
        let box = arcBox(arc, size: size, stage: stage)
        let gone = PixelTurn.arcGone(past, cells: arc.cells)
        drawCells(arc, from: gone, in: box, &context)
        let start = arcSun(arc, in: box)
        let goal = restSun(clockFoot)
        let share = PixelTurn.sun(past)
        let spot = PixelSpot(
            x: PixelTurn.mix(start.x, goal.x, share: share),
            y: PixelTurn.mix(start.y, goal.y, share: share),
            unit: grid.unit
        )
        stage.stamp(PixelArtScenery.sun, &context, at: spot, inks: stage.inks)
        var faint = context
        faint.opacity = PixelTurn.cloud(past)
        drawCloud(clockFoot, &faint, stage: stage)
    }

    /// 待機與休息的太陽：大時間那一排靠右
    func restSun(_ clockFoot: CGFloat) -> PixelSpot {
        let sun = PixelArtScenery.sun
        return grid.spot(
            col: grid.col(Tokens.PixelHome.sunShare, width: sun.width),
            foot: PixelFieldLayout.pixels(clockFoot, scale: grid.scale),
            sprite: sun
        )
    }

    /// 大時間那一排靠左的雲（這個時代有雲才畫，只畫一朵），中線跟太陽對齊
    func drawCloud(
        _ clockFoot: CGFloat,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        guard !PixelArtScenery.decor(era).clouds.isEmpty else { return }
        let foot = PixelFieldLayout.pixels(clockFoot, scale: grid.scale)
        let cloud = PixelArtScenery.cloud
        let left = grid.col(Tokens.PixelHome.cloudShare, width: cloud.width)
        let raise = (PixelArtScenery.sun.height - cloud.height) / 2 * grid.unit
        stage.stamp(cloud, &context, col: left, foot: foot - raise)
    }

    /// 弧線的格子與太陽。不補間：走到下一格就直接換位置
    private func drawArc(
        _ arc: PixelSunArc,
        _ context: inout GraphicsContext,
        size: CGSize,
        stage: PixelStage
    ) {
        let box = arcBox(arc, size: size, stage: stage)
        drawCells(arc, from: 0, in: box, &context)
        stage.stamp(
            PixelArtScenery.sun,
            &context,
            at: arcSun(arc, in: box),
            inks: stage.inks
        )
    }

    func arcBox(_ arc: PixelSunArc, size: CGSize, stage: PixelStage) -> CGRect {
        PixelSunArc.box(width: size.width, top: arc.top, horizon: horizon, cell: stage.cell)
    }

    /// 弧線上太陽停在走到的那一格
    func arcSun(_ arc: PixelSunArc, in box: CGRect) -> PixelSpot {
        let share = Double(arc.done) / Double(max(1, arc.cells))
        let side = PixelArtScenery.sun.width * grid.unit
        let mid = corner(PixelSunArc.point(in: box, at: share), side: side)
        return PixelSpot(x: mid.x, y: mid.y, unit: grid.unit)
    }

    /// 弧線的格子，從第 first 格畫起（收下之後從左邊收掉）。一格是場景的 arcCell 格見方，
    /// 位置對到螢幕像素；走過的與還沒走的各合成一個形狀塗一次
    private func drawCells(
        _ arc: PixelSunArc,
        from first: Int,
        in box: CGRect,
        _ context: inout GraphicsContext
    ) {
        let wide = Tokens.PixelHome.arcCell
        var walked = Path()
        var ahead = Path()
        for index in min(first, max(0, arc.cells)) ..< max(0, arc.cells) {
            let spot = cellSpot(arc, index: index, in: box)
            let rect = grid.rect(x: spot.x, y: spot.y, cols: wide, rows: wide)
            if index < arc.done {
                walked.addRect(rect)
            } else {
                ahead.addRect(rect)
            }
        }
        context.fill(ahead, with: .color(Tokens.PixelHome.arcAhead.rgb(dark: dark).color))
        context.fill(walked, with: .color(Tokens.PixelHome.arcWalked.rgb(dark: dark).color))
    }

    /// 弧線第 index 格的左上角在第幾個螢幕像素
    func cellSpot(_ arc: PixelSunArc, index: Int, in box: CGRect) -> (x: Int, y: Int) {
        let share = (Double(index) + 0.5) / Double(max(1, arc.cells))
        let side = Tokens.PixelHome.arcCell * grid.unit
        return corner(PixelSunArc.point(in: box, at: share), side: side)
    }

    /// 以這一點為中心、side 個螢幕像素見方的東西，左上角在第幾個螢幕像素
    func corner(_ point: CGPoint, side: Int) -> (x: Int, y: Int) {
        let left = PixelFieldLayout.pixels(point.x, scale: grid.scale) - side / 2
        let top = PixelFieldLayout.pixels(point.y, scale: grid.scale) - side / 2
        return (max(0, left), max(0, top))
    }

    /// 地面、地面最上緣、地上的小點
    func drawEarth(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        let look = Art.look(era)
        let wide = size.width
        let below = CGRect(x: 0, y: horizon, width: wide, height: max(0, size.height - horizon))
        let edge = CGRect(x: 0, y: horizon, width: wide, height: stage.cell)
        context.fill(Path(below), with: .color(groundTone))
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
