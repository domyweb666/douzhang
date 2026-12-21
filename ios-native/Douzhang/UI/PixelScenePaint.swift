import SwiftUI

private typealias Art = Tokens.TribeArt

/// 畫場景時每一步都要的三樣：格線、顏色、螢幕一點幾個像素。
struct PixelStage {
    let grid: PixelGrid
    let inks: PixelInks
    let displayScale: CGFloat

    /// 一格是幾點
    var cell: CGFloat {
        CGFloat(grid.unit) / displayScale
    }

    /// 照格線擺：左邊在第 col 格、腳踩在第 bottom 列
    func stamp(_ sprite: PixelSprite, _ context: inout GraphicsContext, col: Int, bottom: Int) {
        let spot = grid.spot(col: col, bottom: bottom, sprite: sprite)
        stamp(sprite, &context, at: spot, inks: inks)
    }

    /// 自己指定位置與顏色（建築：格子可能縮小、顏色帶標籤色）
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
            displayScale: displayScale
        )
    }
}

/// 整幅場景怎麼畫：天與地 → 地平線上的東西 → 建築 → 兩邊的精怪或儀式 → 最前面的村民與營火。
/// beat 是第幾拍：單數拍營火換一張、精怪浮起一格；不動的時候都給 0。
struct PixelScenePainter {
    var era: TribeEra
    var buildings: [PixelBuilding]
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    var hasFire: Bool
    var dark: Bool
    var displayScale: CGFloat
    var beat: Int

    func draw(_ context: inout GraphicsContext, size: CGSize) {
        let grid = PixelGrid(
            widthPx: Int(size.width * displayScale),
            heightPx: Int(size.height * displayScale)
        )
        guard grid.cols > 0, grid.rows > 0 else { return }
        let stage = PixelStage(
            grid: grid,
            inks: PixelInks.scene(dark: dark),
            displayScale: displayScale
        )
        drawBackdrop(&context, size: size, stage: stage)
        drawSky(&context, stage: stage)
        drawHorizon(&context, stage: stage)
        drawBuildings(&context, stage: stage)
        drawSpirit(.chatter, left: true, &context, stage: stage)
        drawSpirit(.knocker, left: false, &context, stage: stage)
        drawFront(&context, stage: stage)
    }

    private func fill(_ context: inout GraphicsContext, _ pair: TintPair, _ rect: CGRect) {
        context.fill(Path(rect), with: .color(pair.rgb(dark: dark).color))
    }

    /// 天空、地平線上方那條淡色、地面、地面最上緣、地上的小點
    private func drawBackdrop(_ context: inout GraphicsContext, size: CGSize, stage: PixelStage) {
        let look = Art.look(era)
        let cell = stage.cell
        let wide = size.width
        let horizon = CGFloat(stage.grid.row(Art.horizon)) * cell
        let haze = CGFloat(Art.hazeRows) * cell
        fill(&context, look.sky, CGRect(x: 0, y: 0, width: wide, height: horizon))
        fill(&context, look.haze, CGRect(x: 0, y: horizon - haze, width: wide, height: haze))
        fill(
            &context,
            look.ground,
            CGRect(x: 0, y: horizon, width: wide, height: size.height - horizon)
        )
        fill(&context, look.ridge, CGRect(x: 0, y: horizon, width: wide, height: cell))
        let dots = specks(stage: stage, width: look.speckWidth)
        context.fill(dots, with: .color(look.speck.rgb(dark: dark).color))
    }

    /// 地上的小點：位置照格子算，每次都一樣，不用亂數
    private func specks(stage: PixelStage, width: Int) -> Path {
        var path = Path()
        let grid = stage.grid
        let cell = stage.cell
        let first = grid.row(Art.horizon) + Art.speckStep
        let last = grid.cols - width
        for row in stride(from: first, to: grid.rows, by: Art.speckStep) {
            for col in 0 ..< max(0, last) where (col * 7 + row * 13) % Art.speckEvery == 0 {
                path.addRect(CGRect(
                    x: CGFloat(col) * cell,
                    y: CGFloat(row) * cell,
                    width: CGFloat(width) * cell,
                    height: cell
                ))
            }
        }
        return path
    }

    /// 太陽與雲
    private func drawSky(_ context: inout GraphicsContext, stage: PixelStage) {
        let grid = stage.grid
        let sun = PixelArtScenery.sun
        stage.stamp(
            sun,
            &context,
            col: grid.col(Art.sunShare, width: sun.width),
            bottom: Art.sunTop + sun.height
        )
        let cloud = PixelArtScenery.cloud
        for share in PixelArtScenery.decor(era).clouds {
            let col = grid.col(share, width: cloud.width)
            stage.stamp(cloud, &context, col: col, bottom: Art.cloudLine)
        }
    }

    /// 地平線上：鋪滿的柵欄或石牆，再來是遠處的樹、石頭、旗子
    private func drawHorizon(_ context: inout GraphicsContext, stage: PixelStage) {
        let decor = PixelArtScenery.decor(era)
        let grid = stage.grid
        let foot = grid.row(Art.horizon) + Art.horizonSink
        if let tile = decor.tile, tile.width > 0 {
            // 多鋪一格：寬不夠整除時右邊會多出不到一格，沒鋪到牆會缺一條
            for col in stride(from: 0, to: grid.cols + 1, by: tile.width) {
                stage.stamp(tile, &context, col: col, bottom: foot)
            }
        }
        for prop in decor.far {
            let col = grid.col(prop.share, width: prop.sprite.width)
            stage.stamp(prop.sprite, &context, col: col, bottom: foot)
        }
    }

    private func drawBuildings(_ context: inout GraphicsContext, stage: PixelStage) {
        for plot in PixelLayout.plots(count: buildings.count, grid: stage.grid) {
            let item = buildings[plot.index]
            let sprite = PixelArt.building(item.god, tier: item.tier)
            // 比 16 格窄的圖在自己的位子裡置中
            let inset = (Art.spriteSide - sprite.width) * plot.unit / 2
            var spot = PixelSpot(
                x: plot.x + inset,
                y: plot.bottom - sprite.height * plot.unit,
                unit: plot.unit
            )
            // 還在蓋的：先一層淡灰剪影，再由下往上蓋到幾成
            if item.share < 1 {
                stage.stamp(sprite, &context, at: spot, inks: .ghost(dark: dark))
            }
            let done = sprite.lower(item.share)
            spot.y = plot.bottom - done.height * plot.unit
            stage.stamp(done, &context, at: spot, inks: .building(item.color, dark: dark))
        }
    }

    /// 學會了畫儀式；還在出沒畫精怪（單數拍浮起一格，兩隻錯開）；都不是就不畫
    private func drawSpirit(
        _ kind: TribeSpiritKind,
        left: Bool,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        var sprite: PixelSprite?
        var lift = 0
        if learned.contains(kind) {
            sprite = PixelArt.ritual(kind)
        } else if spirits.contains(kind) {
            sprite = PixelArt.spirit(kind)
            lift = (beat + (left ? 0 : 1)) % 2
        }
        guard let sprite else { return }
        let grid = stage.grid
        let inset = max(0, (Art.edgeColumns - sprite.width) / 2)
        let col = left ? inset : grid.cols - inset - sprite.width
        stage.stamp(sprite, &context, col: col, bottom: grid.row(Art.spiritLine) - lift)
    }

    /// 最前面：左下角的村民、右下角那樣東西（營火、麥田、大旗）
    private func drawFront(_ context: inout GraphicsContext, stage: PixelStage) {
        let decor = PixelArtScenery.decor(era)
        let grid = stage.grid
        let foot = grid.row(Art.propLine)
        var col = Art.cornerInset
        for villager in decor.villagers {
            stage.stamp(villager, &context, col: col, bottom: foot)
            col += villager.width + 1
        }
        guard hasFire else { return }
        let moving = beat % 2 == 1 ? decor.cornerAlt : nil
        let corner = moving ?? decor.corner
        let right = grid.cols - Art.cornerInset - corner.width
        stage.stamp(corner, &context, col: right, bottom: foot)
    }
}
