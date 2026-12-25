import SwiftUI
import UIKit

private typealias Art = Tokens.WidgetArt

/// 中的小工具上面那張部落小圖要畫的東西：哪個時代、蓋好了哪幾樣、幾個村民、有沒有火。
/// 這幾樣沒變，圖就不用重畫。
struct WidgetSceneLook: Equatable {
    var era: TribeEra
    /// 蓋好的東西，照地塊的順序，最多 Art.thingSeats 那麼多樣
    var things: [TribeBuilt]
    var folk: Int
    var hasFire: Bool

    init(_ shot: TribeSnapshot) {
        era = shot.era
        let done = shot.plots.compactMap { plot -> TribeBuilt? in
            if case let .done(built) = plot {
                return built
            }
            return nil
        }
        things = Array(done.prefix(Art.thingSeats.count))
        folk = shot.folk
        hasFire = shot.hasFire
    }
}

/// 部落小圖的畫法。整頁部落（PixelField）整幅縮到小工具那個窗裡，房子只剩十幾點看不出來，
/// 所以另外排：這個時代的天與地、遠處的樹與石頭，蓋好的東西在地平線上站一排，營火與村民在最前面。
/// 圖與顏色跟整頁部落用同一套（PixelArt、PixelInks）。一格畫成一個像素，不會動。
/// 專注中那一張：天色亮一階、太陽升高、村民舉手。
struct WidgetScenePainter {
    var look: WidgetSceneLook
    var scene: WidgetScene
    var dark: Bool

    private var isFocus: Bool {
        scene == .focus
    }

    func draw(_ context: inout GraphicsContext) {
        drawLand(&context)
        drawSky(&context)
        drawThings(&context)
        drawFront(&context)
    }

    /// 天、地、地面最上緣那一條。專注中天空用靠近地平線那一條的顏色（比較亮）。
    private func drawLand(_ context: inout GraphicsContext) {
        let tones = Tokens.TribeArt.look(look.era)
        let sky = isFocus ? tones.haze : tones.sky
        fill(&context, row: 0, rows: Art.horizon, tone: sky)
        fill(&context, row: Art.horizon, rows: Art.rows - Art.horizon, tone: tones.ground)
        fill(&context, row: Art.horizon, rows: 1, tone: tones.ridge)
    }

    private func fill(_ context: inout GraphicsContext, row: Int, rows: Int, tone: TintPair) {
        let rect = CGRect(x: 0, y: row, width: Art.cols, height: rows)
        context.fill(Path(rect), with: .color(tone.rgb(dark: dark).color))
    }

    /// 太陽、雲、遠處的樹與石頭。
    private func drawSky(_ context: inout GraphicsContext) {
        let inks = PixelInks.scene(dark: dark)
        let decor = PixelArtScenery.decor(look.era)
        let sun = PixelArtScenery.sun
        let room = Double(Art.cols - sun.width)
        let sunCol = isFocus ? Int(room * Art.sunShareFocus) : Art.cols - Art.sunInset - sun.width
        let sunTop = isFocus ? Art.sunTopFocus : Art.sunTop
        stamp(sun, &context, col: sunCol, foot: sunTop + sun.height, inks: inks)
        if !decor.clouds.isEmpty {
            let cloud = PixelArtScenery.cloud
            let foot = Art.cloudTop + cloud.height
            stamp(cloud, &context, col: Art.cloudLeft, foot: foot, inks: inks)
        }
        for prop in decor.far {
            let col = Int(Double(Art.cols - prop.sprite.width) * min(1, max(0, prop.share)))
            stamp(prop.sprite, &context, col: col, foot: Art.horizon + Art.farSink, inks: inks)
        }
    }

    /// 蓋好的東西站一排：五個位子平分整個寬，照 thingSeats 的順序坐。
    private func drawThings(_ context: inout GraphicsContext) {
        let seats = Art.thingSeats
        let wide = Art.cols / max(1, seats.count)
        for (index, built) in look.things.enumerated() where seats.indices.contains(index) {
            let sprite = built.sprite
            let col = seats[index] * wide + (wide - sprite.width) / 2
            let inks = PixelInks.building(built.color, dark: dark)
            stamp(sprite, &context, col: col, foot: Art.horizon + Art.thingSink, inks: inks)
        }
    }

    /// 最前面：正中間的營火、兩邊的村民（專注中舉手）。
    private func drawFront(_ context: inout GraphicsContext) {
        let inks = PixelInks.scene(dark: dark)
        let foot = Art.rows - Art.frontFoot
        let mid = Art.cols / 2
        if look.hasFire {
            let fire = PixelArtScenery.campfire
            stamp(fire, &context, col: mid - fire.width / 2, foot: foot, inks: inks)
        }
        let looks = PixelArt.folkLooks(look.era)
        let pose: PixelPose = isFocus ? .raise : .walk
        for (index, seat) in Art.folkSeats.prefix(max(0, look.folk)).enumerated() {
            let sprite = PixelArt.folk(index, pose: pose, looks: looks)
            stamp(sprite, &context, col: mid + seat, foot: foot, inks: inks)
        }
    }

    /// 左邊在第 col 格、腳踩在第 foot 格。
    private func stamp(
        _ sprite: PixelSprite,
        _ context: inout GraphicsContext,
        col: Int,
        foot: Int,
        inks: PixelInks
    ) {
        let spot = PixelSpot(x: col, y: foot - sprite.height, unit: 1)
        PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: 1)
    }
}

/// 把部落小圖畫成一張圖：cols×rows 個像素，小工具用不補間的方式放大。
@MainActor
enum WidgetScenePaint {
    static func image(_ look: WidgetSceneLook, scene: WidgetScene, dark: Bool) -> UIImage? {
        let painter = WidgetScenePainter(look: look, scene: scene, dark: dark)
        let canvas = Canvas { context, _ in
            painter.draw(&context)
        }
        .frame(width: CGFloat(Art.cols), height: CGFloat(Art.rows))
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 1
        return renderer.uiImage
    }

    static func png(_ look: WidgetSceneLook, scene: WidgetScene, dark: Bool) -> Data? {
        image(look, scene: scene, dark: dark)?.pngData()
    }
}
