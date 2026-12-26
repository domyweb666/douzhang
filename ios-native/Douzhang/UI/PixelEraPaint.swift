import SwiftUI

private typealias Art = Tokens.Era
private typealias Show = Tokens.TreeShowArt

extension PixelStage {
    /// 幾顆灰或光，各有各的濃淡。base 是 row 從第幾個螢幕像素算起，col 從畫面左邊算
    func scatter(
        _ motes: [PixelMote],
        _ context: inout GraphicsContext,
        base: Int,
        tone: Color
    ) {
        for mote in motes where mote.fade > 0 {
            let rect = grid.rect(
                x: mote.col * grid.unit,
                y: base + mote.row * grid.unit,
                cols: mote.side,
                rows: mote.side
            )
            context.fill(Path(rect), with: .color(tone.opacity(mote.fade)))
        }
    }
}

extension PixelEraCue {
    /// 一陣灰的顏色：舊的揚舊時代的土，新的揚新時代的
    func tint(_ tone: PixelEraPuff.Tone) -> TintPair {
        switch tone {
        case .old: Tokens.TribeArt.look(from).speck
        case .new: Tokens.TribeArt.look(into).speck
        case .plain: Tokens.Glow.dust
        }
    }
}

/// 換時代時地平線那一排與地塊怎麼畫（PixelEraBack 的兩層）。past 是第幾秒，樣子都問時間表。
extension PixelFieldPainter {
    /// 換之前的那一份：舊時代，只剩天與地
    func before(_ epoch: PixelEraPlay) -> PixelFieldPainter {
        var next = self
        next.era = epoch.plan.cue.from
        next.isBare = true
        return next
    }

    /// 小花，跟平常一樣長在地上、被地平線那一排與房子蓋住
    func drawMeadow(_ context: inout GraphicsContext) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        drawFlowers(&context, stage: PixelStage(grid: grid, inks: PixelInks.scene(dark: dark)))
    }

    /// 地平線那一排：腳那條線不動，舊的往下沉、新的從地裡長出來；灰疊在前面
    func drawSkyline(
        _ plan: PixelEraPlan,
        at past: Double,
        _ context: inout GraphicsContext
    ) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        let bright = PixelStage(grid: grid, inks: .flash(Art.flash, dark: dark))
        let foot = grid.horizonPx + Tokens.TribeArt.horizonSink * grid.unit
        for block in plan.showsOlds(at: past) ? plan.olds : plan.news {
            let stand = plan.stand(block, at: past)
            let sprite = block.sprite
            let tall = sprite.height
            guard stand.rows > 0 else { continue }
            let brush = stand.isFlash ? bright : stage
            if stand.rows >= tall, stand.squash == 0 {
                brush.stamp(sprite, &context, col: block.col, foot: foot)
            } else {
                let spot = grid.spot(col: block.col, foot: foot, sprite: sprite)
                brush.stamp(sprite, &context, at: spot, inks: brush.inks) { row in
                    stand.line(row, tall: tall)
                }
            }
        }
        for dust in plan.dust(at: past, isSkyline: true) {
            let tone = plan.cue.tint(dust.tone).rgb(dark: dark).color
            stage.scatter(dust.motes, &context, base: foot, tone: tone)
        }
    }

    /// 畫面上每一排地，與夾在前後的客人留下的東西、選著的框，先後跟平常一樣
    func drawPlots(
        _ plan: PixelEraPlan,
        at past: Double,
        _ context: inout GraphicsContext
    ) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        drawGoodies(isBack: true, &context, stage: stage)
        let columns = max(1, TribeRule.gridColumns)
        for row in 0 ..< grid.rows {
            guard let here = plan.row(row, at: past), here.fade > 0 else { continue }
            var layer = context
            layer.opacity = here.fade
            for index in row * columns ..< (row + 1) * columns where plots.indices.contains(index) {
                let spot = PixelPlotSpot(index: index, row: here)
                drawPatch(plan.patch(index, at: past), on: spot, &layer, stage: stage)
            }
        }
        drawGoodies(isBack: false, &context, stage: stage)
        drawPicked(&context)
    }

    /// 一塊地。只有真的狀態是空地才照翻開的進度畫；上面已經有東西（別台同步來的）照真的畫
    private func drawPatch(
        _ patch: PixelEraPatch,
        on spot: PixelPlotSpot,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let state = plots[spot.index]
        guard case .empty = state else {
            drawPlot(state, on: spot, &context, stage: stage)
            return
        }
        switch patch {
        case .usual:
            drawPlot(state, on: spot, &context, stage: stage)
        case .shut:
            let era = TribeRule.eraOpening(row: spot.index / max(1, TribeRule.gridColumns))
            drawPlot(.locked(era), on: spot, &context, stage: stage)
        case let .open(isFlash, isGold):
            if isFlash {
                let flash = Art.flash.rgb(dark: dark).color.opacity(Art.patchFade)
                context.fill(Path(ground(of: spot)), with: .color(flash))
            }
            let gold = Show.plant.rgb(dark: dark).color.opacity(Show.plantOpacity)
            drawMark(spot, tone: isGold ? gold : nil, &context)
        }
    }
}
