import CoreGraphics
import Foundation

/// 地圖的畫紙：一個數字是一個像素。畫好變成一張小圖，放大交給系統，
/// 所以整張地圖也只有幾百 KB，拖的時候只是搬一張圖。
struct LandPaper {
    let wide: Int
    let tall: Int
    private(set) var dots: [UInt32]

    /// 透明的一張
    init(wide: Int, tall: Int) {
        self.wide = max(0, wide)
        self.tall = max(0, tall)
        dots = Array(repeating: 0, count: self.wide * self.tall)
    }

    /// 塗一塊，超出畫紙的自動切掉
    mutating func fill(_ tone: UInt32, _ box: LandBox) {
        let left = max(0, box.x)
        let right = min(wide, box.x + box.wide)
        let top = max(0, box.y)
        let bottom = min(tall, box.y + box.tall)
        guard left < right, top < bottom else { return }
        for row in top ..< bottom {
            for dot in (row * wide + left) ..< (row * wide + right) {
                dots[dot] = tone
            }
        }
    }

    /// 把另一張的一塊原樣搬過來，左上角放在 (x, y)
    mutating func copy(_ box: LandBox, of other: LandPaper, x: Int, y: Int) {
        for down in 0 ..< box.tall {
            for across in 0 ..< box.wide {
                guard let tone = other.tone(x: box.x + across, y: box.y + down) else { continue }
                fill(tone, LandBox(x + across, y + down, 1, 1))
            }
        }
    }

    /// 紙外面是 nil
    func tone(x: Int, y: Int) -> UInt32? {
        guard x >= 0, y >= 0, x < wide, y < tall else { return nil }
        return dots[y * wide + x]
    }

    func image() -> CGImage? {
        guard wide > 0, tall > 0, let space = CGColorSpace(name: CGColorSpace.sRGB) else {
            return nil
        }
        let data = dots.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        // 一個像素是 0xAARRGGBB；透明的只有整顆都是 0 的
        let order = CGBitmapInfo.byteOrder32Little.rawValue
        let alpha = CGImageAlphaInfo.premultipliedFirst.rawValue
        return CGImage(
            width: wide,
            height: tall,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: wide * MemoryLayout<UInt32>.size,
            space: space,
            bitmapInfo: CGBitmapInfo(rawValue: order | alpha),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

/// 地圖用的顏色換成像素值。淺色、深色各算一次就好。
struct LandInks {
    private let dyes: [LandDye: UInt32]
    private let sprite: [Character: UInt32]

    private static let light = LandInks(dark: false)
    private static let dark = LandInks(dark: true)

    static func scene(dark isDark: Bool) -> LandInks {
        isDark ? dark : light
    }

    private init(dark isDark: Bool) {
        dyes = Tokens.Land.dyes.mapValues { LandInks.pixel($0.rgb(dark: isDark)) }
        sprite = Tokens.TribeArt.palette.mapValues { LandInks.pixel($0.rgb(dark: isDark)) }
    }

    /// 表上沒有的是透明（測試查過每一種都有）
    subscript(_ dye: LandDye) -> UInt32 {
        dyes[dye] ?? 0
    }

    /// 像素圖的一個字；色盤裡沒有的回 nil，不畫
    func ink(_ key: Character) -> UInt32? {
        sprite[key]
    }

    static func pixel(_ color: RGB) -> UInt32 {
        let most = 255.0
        let parts = [color.red, color.green, color.blue].map { part in
            UInt32(TribeRule.whole((min(1, max(0, part)) * most).rounded()))
        }
        return parts.reduce(UInt32(UInt8.max)) { ($0 << 8) | $1 }
    }
}

/// 地上的小點、霧的形狀怎麼散：同一張地圖的同一格每次都一樣。
/// 算法照原型 src.html 的 hash，畫出來才會跟多米看過的一樣。
struct LandNoise: Equatable {
    var seed: UInt32

    func value(_ index: Int, _ salt: Int) -> UInt32 {
        let place = UInt32(truncatingIfNeeded: index + 1) &* 374_761_393
        let kind = UInt32(truncatingIfNeeded: salt + 7) &* 668_265_263
        let sum = place &+ kind &+ (seed &* 69069)
        let mixed = (sum ^ (sum >> 13)) &* 1_274_126_177
        return mixed ^ (mixed >> 16)
    }

    /// 0 到 count - 1
    func roll(_ index: Int, _ salt: Int, _ count: Int) -> Int {
        Int((UInt64(value(index, salt)) * UInt64(max(0, count))) >> 32)
    }

    /// 0...1，不含 1
    func share(_ index: Int, _ salt: Int) -> Double {
        Double(value(index, salt)) / (Double(UInt32.max) + 1)
    }
}
