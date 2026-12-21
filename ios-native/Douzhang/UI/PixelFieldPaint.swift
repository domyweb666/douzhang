import SwiftUI

private typealias Art = Tokens.TribeArt

/// 畫場景時每一步都要的兩樣：格子（含螢幕一點幾個像素）、顏色。
struct PixelStage {
    let grid: PixelFieldGrid
    let inks: PixelInks

    /// 一格是幾點
    var cell: CGFloat {
        CGFloat(grid.unit) / grid.scale
    }

    /// 照格子擺：左邊在第 col 格、腳踩在第 foot 個螢幕像素
    func stamp(_ sprite: PixelSprite, _ context: inout GraphicsContext, col: Int, foot: Int) {
        let spot = grid.spot(col: col, foot: foot, sprite: sprite)
        stamp(sprite, &context, at: spot, inks: inks)
    }

    /// 自己指定位置與顏色（地塊上的東西：顏色帶標籤色，或是淡灰剪影）
    func stamp(
        _ sprite: PixelSprite,
        _ context: inout GraphicsContext,
        at spot: PixelSpot,
        inks custom: PixelInks
    ) {
        PixelPainter.draw(
            sprite,
            in: &context,
            at: spot,
            inks: custom,
            displayScale: grid.scale
        )
    }
}

/// 場景不會動的那一層：天與地 → 地平線上的東西 → 24 塊地 → 選著的那一塊的框。
/// 會動的（精怪、營火、村民、光點）在 PixelFolkPainter，疊在這一層上面，
/// 這樣村民每走一步只重畫他們那一層。
struct PixelFieldPainter {
    var era: TribeEra
    var plots: [TribePlotState]
    var picked: Int?
    var dark: Bool
    var grid: PixelFieldGrid

    func draw(_ context: inout GraphicsContext, size: CGSize) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        drawBackdrop(&context, size: size, stage: stage)
        drawSky(&context, stage: stage)
        drawHorizon(&context, stage: stage)
        for index in 0 ..< min(plots.count, TribeRule.plotCount) {
            drawPlot(index, plots[index], &context, stage: stage)
        }
        drawPicked(&context)
    }

    private func fill(_ context: inout GraphicsContext, _ pair: TintPair, _ rect: CGRect) {
        context.fill(Path(rect), with: .color(pair.rgb(dark: dark).color))
    }

    /// 天空、地平線上方那條淡色、地面、地面最上緣、地上的小點
    private func drawBackdrop(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        let look = Art.look(era)
        let cell = stage.cell
        let wide = size.width
        let horizon = CGFloat(grid.horizonPx) / grid.scale
        let haze = min(horizon, CGFloat(Art.hazeRows) * cell)
        fill(&context, look.sky, CGRect(x: 0, y: 0, width: wide, height: horizon))
        fill(&context, look.haze, CGRect(x: 0, y: horizon - haze, width: wide, height: haze))
        fill(
            &context,
            look.ground,
            CGRect(x: 0, y: horizon, width: wide, height: max(0, size.height - horizon))
        )
        fill(&context, look.ridge, CGRect(x: 0, y: horizon, width: wide, height: cell))
        let dots = specks(stage: stage, width: look.speckWidth)
        context.fill(dots, with: .color(look.speck.rgb(dark: dark).color))
    }

    /// 地上的小點：位置照格子算，每次都一樣，不用亂數
    private func specks(stage: PixelStage, width: Int) -> Path {
        var path = Path()
        let cell = stage.cell
        let top = CGFloat(grid.horizonPx) / grid.scale
        let rows = (grid.heightPx - grid.horizonPx) / grid.unit
        let last = grid.cols - width
        for row in stride(from: Art.speckStep, to: rows, by: Art.speckStep) {
            for col in 0 ..< max(0, last) where (col * 7 + row * 13) % Art.speckEvery == 0 {
                path.addRect(CGRect(
                    x: CGFloat(col) * cell,
                    y: top + CGFloat(row) * cell,
                    width: CGFloat(width) * cell,
                    height: cell
                ))
            }
        }
        return path
    }

    /// 太陽與雲：貼著地平線，再上面留給時間與按鈕的字
    private func drawSky(_ context: inout GraphicsContext, stage: PixelStage) {
        let sun = PixelArtScenery.sun
        stage.stamp(
            sun,
            &context,
            col: grid.col(Art.sunShare, width: sun.width),
            foot: grid.horizonPx - Art.sunLift * grid.unit
        )
        let cloud = PixelArtScenery.cloud
        let foot = grid.horizonPx - Art.cloudLift * grid.unit
        for share in PixelArtScenery.decor(era).clouds {
            stage.stamp(cloud, &context, col: grid.col(share, width: cloud.width), foot: foot)
        }
    }

    /// 地平線上：鋪滿的柵欄或石牆，再來是遠處的樹、石頭、旗子
    private func drawHorizon(_ context: inout GraphicsContext, stage: PixelStage) {
        let decor = PixelArtScenery.decor(era)
        let foot = grid.horizonPx + Art.horizonSink * grid.unit
        if let tile = decor.tile, tile.width > 0 {
            // 多鋪一格：寬不夠整除時右邊會多出不到一格，沒鋪到牆會缺一條
            for col in stride(from: 0, to: grid.cols + 1, by: tile.width) {
                stage.stamp(tile, &context, col: col, foot: foot)
            }
        }
        for prop in decor.far {
            let col = grid.col(prop.share, width: prop.sprite.width)
            stage.stamp(prop.sprite, &context, col: col, foot: foot)
        }
    }

    /// 一塊地：還沒開墾的一塊淡色、空地一個小「＋」、在蓋的由下往上長、蓋好的整張
    private func drawPlot(
        _ index: Int,
        _ state: TribePlotState,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        switch state {
        case .locked:
            let tone = Art.mark.rgb(dark: dark).color.opacity(Art.lockedOpacity)
            let rect = grid.rect(
                x: (grid.left(of: index) + 1) * grid.unit,
                y: grid.foot(of: index) - Art.lockedRows * grid.unit,
                cols: Art.plotWide - 2,
                rows: Art.lockedRows
            )
            context.fill(Path(rect), with: .color(tone))
        case .empty:
            drawMark(index, &context)
        case let .site(built):
            drawThing(built, share: built.share, &context, at: index, stage: stage)
        case let .done(built):
            drawThing(built, share: 1, &context, at: index, stage: stage)
        }
    }

    /// 空地正中間的小「＋」。兩筆合成一個形狀再塗：分開塗的話中間那一格會疊兩層、比較深
    private func drawMark(_ index: Int, _ context: inout GraphicsContext) {
        let unit = grid.unit
        let half = Art.markArm / 2
        let mid = (grid.left(of: index) + Art.plotWide / 2) * unit
        let line = grid.foot(of: index) - Art.markLift * unit
        var path = Path()
        path.addRect(grid.rect(x: mid - half * unit, y: line, cols: Art.markArm, rows: 1))
        path.addRect(grid.rect(x: mid, y: line - half * unit, cols: 1, rows: Art.markArm))
        let tone = Art.mark.rgb(dark: dark).color.opacity(Art.markOpacity)
        context.fill(path, with: .color(tone))
    }

    /// 地上的一樣東西：在那塊地裡水平置中、腳踩在那一排的腳上。
    /// 還在蓋的先一層淡灰剪影，再由下往上蓋到幾成
    private func drawThing(
        _ built: TribeBuilt,
        share: Double,
        _ context: inout GraphicsContext,
        at index: Int,
        stage: PixelStage
    ) {
        let sprite = PixelArt.thing(built.god, tier: built.tier)
        let left = grid.left(of: index) + (Art.plotWide - sprite.width) / 2
        let foot = grid.foot(of: index)
        if share < 1 {
            let spot = grid.spot(col: left, foot: foot, sprite: sprite)
            stage.stamp(sprite, &context, at: spot, inks: .ghost(dark: dark))
        }
        let done = sprite.lower(share)
        let spot = grid.spot(col: left, foot: foot, sprite: done)
        stage.stamp(done, &context, at: spot, inks: .building(built.color, dark: dark))
    }

    /// 半頁開著的那一塊：外面一圈一格粗的框（四邊不重疊，顏色才會一樣深）
    private func drawPicked(_ context: inout GraphicsContext) {
        guard let picked, picked >= 0, picked < TribeRule.plotCount else { return }
        let unit = grid.unit
        let left = grid.left(of: picked) * unit
        let foot = grid.foot(of: picked)
        let top = foot - Art.plotTall * unit
        let right = left + (Art.plotWide - 1) * unit
        let sides = Art.plotTall - 2
        var path = Path()
        path.addRect(grid.rect(x: left, y: top, cols: Art.plotWide, rows: 1))
        path.addRect(grid.rect(x: left, y: foot - unit, cols: Art.plotWide, rows: 1))
        path.addRect(grid.rect(x: left, y: top + unit, cols: 1, rows: sides))
        path.addRect(grid.rect(x: right, y: top + unit, cols: 1, rows: sides))
        let tone = Art.pick.rgb(dark: dark).color.opacity(Art.pickOpacity)
        context.fill(path, with: .color(tone))
    }
}
