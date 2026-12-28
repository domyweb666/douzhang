import SwiftUI

/// 同一列裡連著同一個顏色的一段：畫的時候一段填一個長方形，不用一格一格填。
struct PixelRun: Equatable {
    let row: Int
    let col: Int
    let length: Int
    let key: Character
}

/// 一張像素圖：幾行字，每個字對 Tokens.TribeArt.palette 的一個顏色，「.」不畫。
/// 每一行要一樣寬（PixelArtTests 會查）。
struct PixelSprite: Equatable {
    let rows: [String]
    let width: Int
    let runs: [PixelRun]

    var height: Int {
        rows.count
    }

    init(_ rows: [String]) {
        self.rows = rows
        width = rows.map(\.count).max() ?? 0
        runs = rows.enumerated().flatMap { index, text in
            PixelSprite.runs(in: text, row: index)
        }
    }

    private static func runs(in text: String, row: Int) -> [PixelRun] {
        let clear = Tokens.TribeArt.clearKey
        var found: [PixelRun] = []
        var start = 0
        var current: Character?
        for (col, key) in text.enumerated() {
            if key == current {
                continue
            }
            if let current, current != clear {
                found.append(PixelRun(row: row, col: start, length: col - start, key: current))
            }
            current = key
            start = col
        }
        if let current, current != clear {
            found.append(PixelRun(row: row, col: start, length: text.count - start, key: current))
        }
        return found
    }
}

/// 字 → 實際的顏色。照外觀挑淺色或深色那組；建築再把標籤色換成那條線的顏色。
struct PixelInks {
    private let base: [Character: Color]
    private let extra: [Character: Color]
    private let flat: Color?

    private static let light = Tokens.TribeArt.palette.mapValues(\.light.color)
    private static let dark = Tokens.TribeArt.palette.mapValues(\.dark.color)

    /// 場景裡的樹、石頭、精怪、村民
    static func scene(dark isDark: Bool) -> PixelInks {
        PixelInks(base: isDark ? dark : light, extra: [:], flat: nil)
    }

    /// 一棟建築：屋頂、旗子這些用那條線的標籤色（鮮豔那組），壓深的那個往墨色靠
    static func building(_ color: TomatoColor, dark isDark: Bool) -> PixelInks {
        dyed(Tokens.Tomato.body(color, dark: isDark), dark: isDark)
    }

    /// 標籤色換成指定的那個色（小旗：同色分深淺、計時中的綠黃紅）
    static func dyed(_ body: RGB, dark isDark: Bool) -> PixelInks {
        let art = Tokens.TribeArt.self
        let shade = Grow.ripeColor(art.tagShadeMix, unripe: Tokens.Tomato.ink, ripe: body)
        return PixelInks(
            base: isDark ? dark : light,
            extra: [art.tagKey: body.color, art.tagShadeKey: shade.color],
            flat: nil
        )
    }

    /// 還沒蓋的：整張同一個淡灰，只剩輪廓
    static func ghost(dark isDark: Bool) -> PixelInks {
        let art = Tokens.TribeArt.self
        let tone = art.ghost.rgb(dark: isDark).color.opacity(art.ghostOpacity)
        return PixelInks(base: light, extra: [:], flat: tone)
    }

    /// 樹頁還沒開的那一排：整張灰階再退淡，看得出是哪一棟（不用濾鏡，捲動才不會重畫）
    static func faded(_ color: TomatoColor, dark isDark: Bool) -> PixelInks {
        let art = Tokens.TribeArt.self
        let body = Tokens.Tomato.body(color, dark: isDark)
        let shade = Grow.ripeColor(art.tagShadeMix, unripe: Tokens.Tomato.ink, ripe: body)
        return PixelInks(
            base: isDark ? darkGray : lightGray,
            extra: [art.tagKey: gray(body), art.tagShadeKey: gray(shade)],
            flat: nil
        )
    }

    private static let lightGray = palette.mapValues { gray($0.light) }
    private static let darkGray = palette.mapValues { gray($0.dark) }
    private static let palette = Tokens.TribeArt.palette

    private static func gray(_ tone: RGB) -> Color {
        let level = tone.luminance.squareRoot()
        return RGB(red: level, green: level, blue: level).color
            .opacity(Tokens.GrovePage.faded)
    }

    /// 剛蓋好閃的那一下：整張同一個亮色
    static func flash(_ tone: TintPair, dark isDark: Bool) -> PixelInks {
        PixelInks(base: light, extra: [:], flat: tone.rgb(dark: isDark).color)
    }

    /// 色盤裡沒有的字回 nil，不畫
    func color(_ key: Character) -> Color? {
        if let flat {
            return base[key] == nil ? nil : flat
        }
        return extra[key] ?? base[key]
    }
}

/// 圖蓋在哪：左上角與一格多大。單位都是螢幕像素，對到整數才不會有縫。
struct PixelSpot: Equatable {
    var x: Int
    var y: Int
    var unit: Int
}

enum PixelPainter {
    static func draw(
        _ sprite: PixelSprite,
        in context: inout GraphicsContext,
        at spot: PixelSpot,
        inks: PixelInks,
        displayScale: CGFloat
    ) {
        let cell = CGFloat(spot.unit) / displayScale
        let left = CGFloat(spot.x) / displayScale
        let top = CGFloat(spot.y) / displayScale
        for run in sprite.runs {
            guard let color = inks.color(run.key) else { continue }
            let rect = CGRect(
                x: left + CGFloat(run.col) * cell,
                y: top + CGFloat(run.row) * cell,
                width: CGFloat(run.length) * cell,
                height: cell
            )
            context.fill(Path(rect), with: .color(color))
        }
    }
}
