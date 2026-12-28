import SwiftUI

private typealias Move = Tokens.SackFx

/// 算過的光芒留著：同一張只畫一次。一整段 S 級二十幾張，跟著 SackLayer 一起丟掉。
@MainActor
final class SackRayBook {
    private var made: [SackRayLook: SackRayImage] = [:]

    func image(_ look: SackRayLook, x: Int, y: Int, stage: PixelKneelStage) -> SackRayImage? {
        if let found = made[look] {
            return found
        }
        let grid = SackRayGrid(look, x: x, y: y, wide: stage.cols, tall: stage.rows)
        let image = SackRayImage(grid, tone: Tokens.Sack.tones[look.level])
        made[look] = image
        return image
    }
}

/// 一張光芒的點陣圖，一格一個像素；畫的時候放大、不糊邊。
struct SackRayImage {
    let grid: SackRayGrid
    let image: Image

    init?(_ grid: SackRayGrid, tone: SackTone) {
        let core = SackRayImage.bytes(tone.core)
        let light = SackRayImage.bytes(tone.light)
        let deep = SackRayImage.bytes(tone.deep)
        var bytes: [UInt8] = []
        bytes.reserveCapacity(grid.inks.count * 4)
        for ink in grid.inks {
            switch ink {
            case .clear: bytes += [0, 0, 0, 0]
            case .core: bytes += core
            case .light: bytes += light
            case .deep: bytes += deep
            }
        }
        guard grid.cols > 0, grid.rows > 0,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let source = CGDataProvider(data: Data(bytes) as CFData),
              let made = CGImage(
                  width: grid.cols,
                  height: grid.rows,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: grid.cols * 4,
                  space: space,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: source,
                  decode: nil,
                  shouldInterpolate: false,
                  intent: .defaultIntent
              ) else { return nil }
        self.grid = grid
        image = Image(decorative: made, scale: 1).interpolation(.none)
    }

    private static func bytes(_ tone: TintPair) -> [UInt8] {
        let ink = tone.light
        return [ink.red, ink.green, ink.blue].map { UInt8(($0 * 255).rounded()) } + [255]
    }
}

/// 光芒這一格要畫的：圖，外面那一圈多大、什麼顏色、中心在第幾格。
struct SackGlare {
    var image: SackRayImage?
    var ring: Double?
    var tone: SackTone
    var row: Int
}

/// 開包在場景裡的那一層：光芒、碎片、包，全部在同一個 Canvas，跟部落同一種格子。
struct SackPainter {
    let place: SackPlace
    let glares: [SackGlare]
    let sparks: [SackSpark]
    let bag: SackBag?
    /// 這趟標籤的顏色
    let goods: Color
    let dark: Bool

    private var cell: CGFloat {
        CGFloat(place.stage.cell)
    }

    func draw(_ context: inout GraphicsContext) {
        for glare in glares {
            draw(glare, &context)
        }
        for spark in sparks {
            let rect = box(col: spark.col, row: spark.row, cols: spark.side, rows: spark.side)
            context.fill(Path(rect), with: .color(color(spark.ink)))
        }
        if let bag {
            draw(bag, &context)
        }
    }

    private func draw(_ glare: SackGlare, _ context: inout GraphicsContext) {
        if let found = glare.image {
            let grid = found.grid
            let rect = box(col: grid.left, row: grid.top, cols: grid.cols, rows: grid.rows)
            context.draw(found.image, in: rect)
        }
        if let ring = glare.ring {
            let path = circle(ring, row: glare.row)
            context.fill(path, with: .color(glare.tone.core.light.color))
        }
    }

    /// 往外散的那一圈：一列一列找圈上的格子，連著的合成一條
    private func circle(_ ring: Double, row middle: Int) -> Path {
        var path = Path()
        let far = Int((ring + Move.ringHalf).rounded(.up))
        let center = place.stage.cols / 2
        for down in -far ... far {
            let outer = SackPainter.half(ring + Move.ringHalf, down: down)
            guard outer >= 0 else { continue }
            let inner = SackPainter.half(ring - Move.ringHalf, down: down)
            let row = middle + down
            if inner < 0 {
                path.addRect(box(col: center - outer, row: row, cols: outer * 2 + 1, rows: 1))
            } else if outer > inner {
                let wide = outer - inner
                path.addRect(box(col: center - outer, row: row, cols: wide, rows: 1))
                path.addRect(box(col: center + inner + 1, row: row, cols: wide, rows: 1))
            }
        }
        return path
    }

    /// 半徑 reach 的圓在往下 down 格那一列，往旁邊最遠到第幾格；那一列碰不到是 -1
    private static func half(_ reach: Double, down: Int) -> Int {
        let left = reach * reach - Double(down * down)
        guard reach > 0, left >= 0 else { return -1 }
        return Int(left.squareRoot())
    }

    private func draw(_ bag: SackBag, _ context: inout GraphicsContext) {
        let sprite = PixelArtSack.bag
        let inks = PixelInks.scene(dark: dark)
        let wide = CGFloat(bag.wide) * cell
        let tall = CGFloat(bag.tall) * cell
        let middle = CGFloat(place.midX + bag.col * place.stage.cell)
        let left = middle - wide * CGFloat(sprite.width) / 2
        let foot = CGFloat(place.y(row: Double(place.line) + bag.foot))
        let top = foot - tall * CGFloat(sprite.height)
        for run in sprite.runs {
            guard let color = inks.color(run.key) else { continue }
            // 每一邊各自對到螢幕像素：放大的倍數不是整格，沒對齊格子中間會有細縫
            let from = snapped(left + CGFloat(run.col) * wide)
            let high = snapped(top + CGFloat(run.row) * tall)
            let into = snapped(left + CGFloat(run.col + run.length) * wide)
            let low = snapped(top + CGFloat(run.row + 1) * tall)
            let rect = CGRect(x: from, y: high, width: into - from, height: low - high)
            context.fill(Path(rect), with: .color(color))
        }
    }

    private func snapped(_ value: CGFloat) -> CGFloat {
        let scale = CGFloat(place.stage.scale)
        return (value * scale).rounded() / scale
    }

    /// 第幾格到第幾格在這一層的框
    private func box(col: Int, row: Int, cols: Int, rows: Int) -> CGRect {
        CGRect(
            x: CGFloat(col) * cell,
            y: CGFloat(place.y(row: Double(row))),
            width: CGFloat(cols) * cell,
            height: CGFloat(rows) * cell
        )
    }

    private func color(_ ink: SackSpark.Ink) -> Color {
        let tones = Tokens.Sack.tones
        return switch ink {
        case .goods: goods
        case .white: Tokens.Sack.white.light.color
        case let .light(level): tones[level].light.light.color
        case let .deep(level): tones[level].deep.light.color
        case let .core(level): tones[level].core.light.color
        }
    }
}
