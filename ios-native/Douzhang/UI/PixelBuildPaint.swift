import SwiftUI

private typealias Art = Tokens.Layers

extension PixelStage {
    /// 一張圖只畫其中幾列：line 回那一列（0 是最上面）畫在第幾列，nil 不畫。不另外拼一張圖
    func stamp(
        _ sprite: PixelSprite,
        _ context: inout GraphicsContext,
        at spot: PixelSpot,
        inks custom: PixelInks,
        line: (Int) -> Int?
    ) {
        for run in sprite.runs {
            guard let row = line(run.row), let color = custom.color(run.key) else { continue }
            let rect = grid.rect(
                x: spot.x + run.col * spot.unit,
                y: spot.y + row * spot.unit,
                cols: run.length,
                rows: 1
            )
            context.fill(Path(rect), with: .color(color))
        }
    }
}

extension TribePlotState {
    /// 地上的那一樣東西：蓋到一半與蓋好的；空地、還沒開的是 nil
    var built: TribeBuilt? {
        switch self {
        case let .site(built), let .done(built): built
        case .empty, .locked: nil
        }
    }
}

/// 正在一層一層疊的那一塊：怎麼疊、蓋的是什麼。
struct PixelRising {
    let build: PixelBuildPlay
    let built: TribeBuilt
}

/// 正在蓋的那一塊地，自己一小張，夾在編號前後的地中間：前面那幾排的房子照樣蓋得住它（PixelFieldBack）。
extension PixelFieldPainter {
    /// 那一小張在場景的哪裡（點）。對齊螢幕像素，跟畫在整張裡同一個位置
    func area(of build: PixelBuildPlay) -> CGRect {
        let room = build.room
        return grid.rect(
            x: (grid.left(of: build.plot) + room.left) * grid.unit,
            y: grid.foot(of: build.plot) - room.tall * grid.unit,
            cols: room.cols,
            rows: room.tall
        )
    }

    /// 空地的「＋」閃兩下 → 架子、一層一層疊上去 → 架子倒掉、壓一格閃一下。
    /// 還沒開始疊（半頁正在收）畫送之前的樣子
    func drawBuild(_ rising: PixelRising, time: Double, _ context: inout GraphicsContext) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        let (build, built) = (rising.build, rising.built)
        let past = build.past(time)
        let frame = build.layers.frame(at: past)
        if build.showsMark(at: past) {
            let blink = (frame.isBlink ? Art.bright : Art.dim).rgb(dark: dark).color
            drawMark(grid.usual(build.plot), tone: past < 0 ? nil : blink, &context)
            return
        }
        let sprite = built.sprite
        let left = grid.left(of: build.plot) + (Tokens.TribeArt.plotWide - sprite.width) / 2
        let foot = grid.foot(of: build.plot)
        let spot = grid.spot(col: left, foot: foot, sprite: sprite)
        if build.showsGhost(at: past) {
            stage.stamp(sprite, &context, at: spot, inks: .ghost(dark: dark))
        }
        drawPosts(frame, wide: sprite.width, at: spot, foot: foot, &context)
        let inks: PixelInks = frame.isFlash
            ? .flash(Art.bright, dark: dark) : .building(built.color, dark: dark)
        let tall = sprite.height
        stage.stamp(sprite, &context, at: spot, inks: inks) { frame.settled($0, tall: tall) }
        if frame.fresh > 0 {
            let aside = grid.spot(col: left + frame.sway, foot: foot, sprite: sprite)
            stage.stamp(sprite, &context, at: aside, inks: inks) { frame.falling($0, tall: tall) }
        }
    }

    /// 架子：圖的左右各一根柱子，上面橫的一條
    private func drawPosts(
        _ frame: PixelLayersFrame,
        wide: Int,
        at spot: PixelSpot,
        foot: Int,
        _ context: inout GraphicsContext
    ) {
        guard frame.posts > 0 else { return }
        let unit = grid.unit
        let inks = PixelInks.scene(dark: dark)
        let top = foot - frame.posts * unit
        var posts = Path()
        for x in [spot.x - unit, spot.x + wide * unit] {
            posts.addRect(grid.rect(x: x, y: top, cols: 1, rows: frame.posts))
        }
        if let wood = inks.color("B") {
            context.fill(posts, with: .color(wood))
        }
        if frame.hasBar, let wood = inks.color("b") {
            let bar = grid.rect(
                x: spot.x - unit,
                y: top + Art.barDrop * unit,
                cols: wide + 2,
                rows: 1
            )
            context.fill(Path(bar), with: .color(wood))
        }
    }
}

extension PixelFolkPainter {
    /// 每放一層揚的灰、蓋好往兩邊散的灰與往外散的光點：在營火與村民後面
    func drawBuildDust(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let build, !still, grid.shows(build.plot) else { return }
        let past = build.past(time)
        let left = grid.left(of: build.plot) + (Tokens.TribeArt.plotWide - build.wide) / 2
        let foot = grid.foot(of: build.plot)
        let tone = Tokens.Glow.dust.rgb(dark: dark).color
        for mote in build.dust(at: past) {
            let rect = grid.rect(
                x: (left + mote.col) * grid.unit,
                y: foot + mote.row * grid.unit,
                cols: mote.side,
                rows: mote.side
            )
            context.fill(Path(rect), with: .color(tone.opacity(mote.fade)))
        }
        for mote in build.sparks(at: past) {
            stage.stamp(
                PixelArtSmalls.spark,
                &context,
                col: left + mote.col,
                foot: foot + mote.row * grid.unit
            )
        }
    }
}
