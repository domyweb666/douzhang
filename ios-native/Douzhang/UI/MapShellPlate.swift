import CoreGraphics
import Foundation

/// 一張一格一個像素的小圖：在記憶體裡填好顏色，再變成圖。放多大由圖層決定，這裡不管。
struct MapPlate {
    let wide: Int
    let tall: Int
    /// 0 是透明；其他是不透明的 0xFFRRGGBB
    private var pixels: [UInt32]

    init(wide: Int, tall: Int) {
        self.wide = wide
        self.tall = tall
        pixels = Array(repeating: 0, count: wide * tall)
    }

    /// 填一塊長方形，超出去的不畫
    mutating func fill(x: Int, y: Int, cols: Int, rows: Int, _ ink: UInt32) {
        let left = max(0, x)
        let right = min(wide, x + cols)
        guard left < right else { return }
        for row in max(0, y) ..< max(max(0, y), min(tall, y + rows)) {
            for col in left ..< right {
                pixels[row * wide + col] = ink
            }
        }
    }

    /// 蓋一張像素圖，左上角在 x、y
    mutating func stamp(_ sprite: PixelSprite, x: Int, y: Int, inks: [Character: UInt32]) {
        for run in sprite.runs {
            guard let ink = inks[run.key] else { continue }
            fill(x: x + run.col, y: y + run.row, cols: run.length, rows: 1, ink)
        }
    }

    func image() -> CGImage? {
        let data = pixels.withUnsafeBufferPointer { Data(buffer: $0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let info = CGBitmapInfo.byteOrder32Little.rawValue
            | CGImageAlphaInfo.premultipliedFirst.rawValue
        return CGImage(
            width: wide,
            height: tall,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: wide * 4,
            space: space,
            bitmapInfo: CGBitmapInfo(rawValue: info),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

extension RGB {
    /// 不透明的 0xFFRRGGBB
    var argb: UInt32 {
        func byte(_ part: Double) -> UInt32 {
            UInt32((min(1, max(0, part)) * 255).rounded())
        }
        return 0xFF00_0000 | byte(red) << 16 | byte(green) << 8 | byte(blue)
    }

    func mixed(with other: RGB, by share: Double) -> RGB {
        RGB(
            red: red + (other.red - red) * share,
            green: green + (other.green - green) * share,
            blue: blue + (other.blue - blue) * share
        )
    }
}
