import SwiftUI

private typealias Art = Tokens.TribeArt
private typealias Show = Tokens.TreeShowArt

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

/// 場景不會動的那一層，分兩張畫（PixelFieldBack）：天空那張是天、彩虹、太陽與雲；
/// 地面那張疊在上面，是地 → 地平線上的東西 → 遠遠的人影 → 畫面上排到的地 → 選著的那一塊的框。
/// 正在蓋房子時地面從那一塊切開（rising）：drawLand 畫到它前一塊，drawFront 從它後一塊接著畫。
/// 會動的（精怪、營火、村民、光點）在 PixelFolkPainter，疊在這一層上面，
/// 這樣村民每走一步只重畫他們那一層。
struct PixelFieldPainter {
    var era: TribeEra
    var plots: [TribePlotState]
    var picked: Int?
    var dark: Bool
    var grid: PixelFieldGrid
    /// 計時中的進度 0...1（已經夾好的）：太陽升到幾成、天色亮到幾成。1＝平常
    var dawn = 1.0
    /// 計時中太陽走的弧線（PixelSunArc.swift）；nil＝不畫
    var arc: PixelSunArc?
    /// 首頁待機與休息時太陽與雲的腳在哪（點）；nil＝照平常貼著地平線
    var clockFoot: CGFloat?
    /// 計時中遠遠的人影（PixelTrek.swift）
    var trek: PixelTrek?
    /// 客人留下的東西（PixelGuests.swift）
    var goodies: [Int] = []
    /// 點過的祭典：這一層只畫不會動的彩虹與小花（PixelShowSky.swift、PixelShowGround.swift）
    var shows = PixelShows()
    /// 選地模式：空地的「＋」變金色
    var planting = false
    /// 正在蓋的那一塊地（PixelBuildPaint.swift）；疊完了、沒有在蓋的照 plots 畫
    var build: PixelBuildPlay?
    /// 換時代時底下那一對只畫天與地：小花、地平線上的、地塊疊在兩個時代的天地上面（PixelEraBack.swift）
    var isBare = false

    /// 正在一層一層疊的那一塊；疊完了、畫面上沒排到、地上沒有東西是 nil，全部照 plots 畫
    var rising: PixelRising? {
        guard !isBare, let build, !build.isRaised, grid.shows(build.plot),
              plots.indices.contains(build.plot),
              let built = plots[build.plot].built else { return nil }
        return PixelRising(build: build, built: built)
    }

    /// 天空那一張。play 有值＝正在演收下換頁或按開始，past 是第幾秒
    /// （PixelFieldSky.swift、PixelFieldSunup.swift）
    func drawAir(
        _ context: inout GraphicsContext,
        size: CGSize,
        play: PixelSkyPlay?,
        past: Double
    ) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        var tones: (sky: Color, haze: Color)?
        if case .sunup = play {
            tones = sunupTones(past)
        }
        drawHeaven(&context, size: size, stage: stage, tones: tones)
        drawRainbow(&context, stage: stage)
        switch play {
        case let .turn(turn) where clockFoot != nil:
            drawTurn(turn.arc, past: past, &context, size: size, stage: stage)
        case let .sunup(sunup) where arc != nil:
            drawSunup(sunup, past: past, &context, size: size, stage: stage)
        default:
            drawSky(&context, size: size, stage: stage)
        }
    }

    /// 地面那一張，疊在天空上面：還在地平線下面的太陽被地面蓋住。
    /// 正在蓋房子時只畫到那一塊的前一塊，後面的在 drawFront
    func drawLand(_ context: inout GraphicsContext, size: CGSize) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        drawEarth(&context, size: size, stage: stage)
        guard !isBare else { return }
        drawFlowers(&context, stage: stage)
        drawHorizon(&context, stage: stage)
        drawTrek(&context, stage: stage)
        drawGoodies(isBack: true, &context, stage: stage)
        guard let rising else {
            drawFront(&context, after: -1)
            return
        }
        for index in 0 ..< rising.build.plot {
            drawPlot(plots[index], on: grid.usual(index), &context, stage: stage)
        }
    }

    /// 編號在 plot 之後的地、前面那排客人留下的東西、選著的框。
    /// 照編號由小到大：後面的排先畫，前面的房子會蓋到後面那一排的下緣
    func drawFront(_ context: inout GraphicsContext, after plot: Int) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        for index in plots.indices where index > plot && index < grid.shown {
            drawPlot(plots[index], on: grid.usual(index), &context, stage: stage)
        }
        drawGoodies(isBack: false, &context, stage: stage)
        drawPicked(&context)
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
    func drawPlot(
        _ state: TribePlotState,
        on spot: PixelPlotSpot,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        switch state {
        case .locked:
            let tone = Art.mark.rgb(dark: dark).color.opacity(Art.lockedOpacity)
            context.fill(Path(ground(of: spot)), with: .color(tone))
        case .empty:
            drawMark(spot, tone: nil, &context)
        case let .site(built):
            drawThing(built, share: built.share, &context, on: spot, stage: stage)
        case let .done(built):
            drawThing(built, share: 1, &context, on: spot, stage: stage)
        }
    }

    /// 還沒開墾的那塊淡色鋪在哪（點）；換時代翻開那一下的閃白也是這一塊。
    /// 一排變矮時跟著矮，上面留一格跟後面那一排隔開
    func ground(of spot: PixelPlotSpot) -> CGRect {
        let tall = max(1, min(Art.lockedRows, spot.row.pitch - 1))
        return grid.rect(
            x: (grid.left(of: spot.index) + 1) * grid.unit,
            y: spot.row.foot - tall * grid.unit,
            cols: Art.plotWide - 2,
            rows: tall
        )
    }

    /// 空地正中間的小「＋」；tone 是要動工了正在閃的、剛翻開的顏色，nil 是平常。
    /// 兩筆合成一個形狀再塗：分開塗的話中間那一格會疊兩層、比較深
    func drawMark(_ spot: PixelPlotSpot, tone: Color?, _ context: inout GraphicsContext) {
        let unit = grid.unit
        let half = Art.markArm / 2
        let mid = (grid.left(of: spot.index) + Art.plotWide / 2) * unit
        let line = spot.row.foot - Art.markLift * unit
        var path = Path()
        path.addRect(grid.rect(x: mid - half * unit, y: line, cols: Art.markArm, rows: 1))
        path.addRect(grid.rect(x: mid, y: line - half * unit, cols: 1, rows: Art.markArm))
        let usual = planting
            ? Show.plant.rgb(dark: dark).color.opacity(Show.plantOpacity)
            : Art.mark.rgb(dark: dark).color.opacity(Art.markOpacity)
        context.fill(path, with: .color(tone ?? usual))
    }

    /// 地上的一樣東西：在那塊地裡水平置中、腳踩在那一排的腳上。
    /// 還在蓋的先一層淡灰剪影，再由下往上蓋到幾成。
    /// 換時代時跟著那一排跳、落地壓一格、被掃到閃一下
    private func drawThing(
        _ built: TribeBuilt,
        share: Double,
        _ context: inout GraphicsContext,
        on spot: PixelPlotSpot,
        stage: PixelStage
    ) {
        let sprite = built.sprite
        let left = grid.left(of: spot.index) + (Art.plotWide - sprite.width) / 2
        let foot = spot.row.foot - spot.row.lift * grid.unit
        if share < 1 {
            let place = grid.spot(col: left, foot: foot, sprite: sprite)
            stage.stamp(sprite, &context, at: place, inks: .ghost(dark: dark))
        }
        let done = sprite.lower(share)
        let place = grid.spot(col: left, foot: foot, sprite: done)
        let inks: PixelInks = spot.row.isFlash
            ? .flash(Tokens.Era.flash, dark: dark) : .building(built.color, dark: dark)
        guard spot.row.squash > 0 else {
            stage.stamp(done, &context, at: place, inks: inks)
            return
        }
        let tall = done.height
        let flat = PixelEraStand(rows: tall, squash: spot.row.squash)
        stage.stamp(done, &context, at: place, inks: inks) { flat.line($0, tall: tall) }
    }

    /// 半頁開著的那一塊：外面一圈一格粗的框（四邊不重疊，顏色才會一樣深）
    func drawPicked(_ context: inout GraphicsContext) {
        guard let picked, grid.shows(picked) else { return }
        let unit = grid.unit
        let left = grid.left(of: picked) * unit
        let foot = grid.foot(of: picked)
        let top = foot - grid.pitch * unit
        let right = left + (Art.plotWide - 1) * unit
        let sides = grid.pitch - 2
        var path = Path()
        path.addRect(grid.rect(x: left, y: top, cols: Art.plotWide, rows: 1))
        path.addRect(grid.rect(x: left, y: foot - unit, cols: Art.plotWide, rows: 1))
        path.addRect(grid.rect(x: left, y: top + unit, cols: 1, rows: sides))
        path.addRect(grid.rect(x: right, y: top + unit, cols: 1, rows: sides))
        let tone = Art.pick.rgb(dark: dark).color.opacity(Art.pickOpacity)
        context.fill(path, with: .color(tone))
    }
}
