import SwiftUI

private typealias Art = Tokens.Sunup

/// 按開始之後天空要演的那一段：太陽沉下去、天色變暮色再變清晨、弧線冒出來、太陽從左邊升起來
/// （PixelSunup 算幾成）。最後一格剛好是計時中的樣子，演完換回平常的畫法看不出來。
struct PixelSkySunup: Equatable {
    /// 按下的時刻（秒）
    var start: Double
    /// 截圖走查用：定格在第幾秒
    var hold: Double?
    /// 待機時太陽與雲的腳在哪（場景的座標，點）
    var clockFoot: CGFloat
    /// 收下換頁還沒轉完就按了開始：轉到第幾秒，太陽與雲從那裡接。沒有在換頁是 nil
    var turned: Double?
}

/// 按開始的天空。底下的地面是另一張、疊在上面，沉下去的太陽才會被地面與佈景擋住。
extension PixelFieldPainter {
    /// 這一格的天空與地平線那條淡色：平常 → 暮色 → 清晨
    func sunupTones(_ past: Double) -> (sky: Color, haze: Color) {
        let look = Tokens.TribeArt.look(era)
        let sky = sunupTone(
            look.sky,
            early: look.dawnSky,
            dusk: Art.dusk,
            share: Art.duskShare,
            past: past
        )
        let haze = sunupTone(
            look.haze,
            early: look.dawnHaze,
            dusk: Art.duskHaze,
            share: Art.duskHazeShare,
            past: past
        )
        return (sky, haze)
    }

    private func sunupTone(
        _ usual: TintPair,
        early: TintPair,
        dusk: TintPair,
        share: Double,
        past: Double
    ) -> Color {
        let day = usual.rgb(dark: dark)
        let morning = early.rgb(dark: dark)
        let evening = PixelDawn.tone(morning, dusk.rgb(dark: dark), share: share)
        let falling = PixelDawn.tone(day, evening, share: PixelSunup.dusk(past))
        // 計時中本來的天色（剛開始就是清晨色）
        let goal = PixelDawn.tone(morning, day, share: dawn)
        return PixelDawn.tone(falling, goal, share: PixelSunup.dawn(past)).color
    }

    /// 雲 → 弧線 → 沉下去的太陽 → 地平線上的暖色 → 升起來的太陽 → 光芒
    func drawSunup(
        _ play: PixelSkySunup,
        past: Double,
        _ context: inout GraphicsContext,
        size: CGSize,
        stage: PixelStage
    ) {
        guard var arc else { return }
        // 剛開始，一格都還沒走：太陽升到弧線的起點
        arc.done = 0
        let box = arcBox(arc, size: size, stage: stage)
        var faint = context
        faint.opacity = PixelSunup.cloud(past) * (play.turned.map(PixelTurn.cloud) ?? 1)
        drawCloud(play.clockFoot, &faint, stage: stage)
        drawDots(arc, at: past, in: box, &context)
        drawFall(play, past: past, in: box, &context, stage: stage)
        drawBands(past, &context)
        drawDaybreak(arcSun(arc, in: box), past: past, &context, stage: stage)
    }

    /// 弧線的點一顆一顆冒出來：剛冒的大一格、亮黃
    private func drawDots(
        _ arc: PixelSunArc,
        at past: Double,
        in box: CGRect,
        _ context: inout GraphicsContext
    ) {
        let wide = Tokens.PixelHome.arcCell
        var plain = Path()
        var hot = Path()
        for index in 0 ..< max(0, arc.cells) {
            let dot = PixelSunup.dot(index, of: arc.cells, at: past)
            guard dot != .hidden else { break }
            let spot = cellSpot(arc, index: index, in: box)
            let grown = dot == .hot ? wide + Art.arcHotGrow : wide
            let rect = grid.rect(x: spot.x, y: spot.y, cols: grown, rows: grown)
            if dot == .hot {
                hot.addRect(rect)
            } else {
                plain.addRect(rect)
            }
        }
        context.fill(plain, with: .color(Tokens.PixelHome.arcAhead.rgb(dark: dark).color))
        context.fill(hot, with: .color(Art.arcHot.rgb(dark: dark).color))
    }

    /// 沉下去的太陽：從大時間右邊（換頁換到一半的從那裡）掉到地平線下，往右偏一點
    private func drawFall(
        _ play: PixelSkySunup,
        past: Double,
        in box: CGRect,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let slid = PixelSunup.slid(past)
        guard slid < 1 else { return }
        let from = fallStart(play, in: box)
        let shift = Art.fallShift * Double(grid.scale) * slid
        let spot = PixelSpot(
            x: from.x + Int(shift.rounded()),
            y: PixelSunup.reach(from.y, sunHidden, share: PixelSunup.sunk(past)),
            unit: grid.unit
        )
        stage.stamp(PixelArtScenery.sun, &context, at: spot, inks: stage.inks)
    }

    private func fallStart(_ play: PixelSkySunup, in box: CGRect) -> PixelSpot {
        let rest = restSun(play.clockFoot)
        guard let turned = play.turned else { return rest }
        let side = PixelArtScenery.sun.width * grid.unit
        let last = corner(PixelSunArc.point(in: box, at: 1), side: side)
        let share = PixelTurn.sun(turned)
        return PixelSpot(
            x: PixelTurn.mix(last.x, rest.x, share: share),
            y: PixelTurn.mix(last.y, rest.y, share: share),
            unit: grid.unit
        )
    }

    /// 整顆躲在地平線下面時，太陽的上緣在第幾個螢幕像素
    private var sunHidden: Int {
        grid.horizonPx + Art.sunSink * grid.unit
    }

    /// 升起時左邊地平線上的幾條暖色
    private func drawBands(_ past: Double, _ context: inout GraphicsContext) {
        let tone = Art.band.rgb(dark: dark).color
        for band in PixelSunup.bands(past) {
            let rect = grid.rect(
                x: 0,
                y: grid.horizonPx - band.lift * grid.unit,
                cols: band.cols,
                rows: Art.bandTall
            )
            context.fill(Path(rect), with: .color(tone.opacity(band.fade)))
        }
    }

    /// 從左邊升起來的太陽與它的光芒。goal 是弧線的起點
    private func drawDaybreak(
        _ goal: PixelSpot,
        past: Double,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let share = PixelSunup.rise(past)
        guard share > 0 else { return }
        let sun = PixelArtScenery.sun
        let high = PixelSunup.reach(sunHidden, goal.y, share: share)
        let spot = PixelSpot(x: goal.x, y: high, unit: grid.unit)
        stage.stamp(sun, &context, at: spot, inks: stage.inks)
        let tone = Art.ray.rgb(dark: dark).color
        let midX = goal.x + sun.width * grid.unit / 2
        let midY = goal.y + sun.height * grid.unit / 2
        for ray in PixelSunup.rays(past) {
            let rect = grid.rect(
                x: midX + ray.col * grid.unit,
                y: midY + ray.row * grid.unit,
                cols: 1,
                rows: 1
            )
            context.fill(Path(rect), with: .color(tone.opacity(ray.fade)))
        }
    }
}
