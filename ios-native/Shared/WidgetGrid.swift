import SwiftUI

/// 小工具畫點陣圖要的幾個換算。純函式。
enum WidgetGridMath {
    /// 一格對到整數個螢幕像素（最少一個）：格與格中間才不會有縫
    static func snapped(_ cell: CGFloat, scale: CGFloat) -> CGFloat {
        guard scale > 0 else { return cell }
        return max(1, (cell * scale).rounded()) / scale
    }

    /// 這張圖最寬的那一行幾格
    static func width(_ rows: [String]) -> Int {
        rows.map(\.count).max() ?? 0
    }

    /// 這張圖用到哪幾個字（「.」不畫），照字的順序：每次畫的先後都一樣
    static func keys(_ rows: [String]) -> [Character] {
        Set(rows.joined()).subtracting(["."]).sorted()
    }

    /// 這串數字拼成一張圖：認得的字照順序排，中間空 digitGap 格；不認得的字跳過。「#」是有、「.」是空
    static func digitRows(_ text: String) -> [String] {
        let found = text.compactMap { PixelDigitArt.glyphs[$0] }
        let tall = found.map(\.count).max() ?? 0
        let space = String(repeating: ".", count: WidgetTokens.digitGap)
        return (0 ..< tall).map { row in
            found.map { $0.indices.contains(row) ? $0[row] : "" }.joined(separator: space)
        }
    }
}

/// 一張格子圖裡某幾個字的那些格子，合成一個形狀一次塗完。同一列連著的格子合成一個長方形。
struct WidgetCells: Shape {
    var rows: [String]
    var keys: Set<Character>

    func path(in rect: CGRect) -> Path {
        let wide = WidgetGridMath.width(rows)
        var path = Path()
        guard wide > 0, !rows.isEmpty else { return path }
        let cell = min(rect.width / CGFloat(wide), rect.height / CGFloat(rows.count))
        for (row, text) in rows.enumerated() {
            var start: Int?
            for (col, key) in (text + ".").enumerated() {
                if keys.contains(key) {
                    start = start ?? col
                } else if let from = start {
                    path.addRect(CGRect(
                        x: rect.minX + CGFloat(from) * cell,
                        y: rect.minY + CGFloat(row) * cell,
                        width: CGFloat(col - from) * cell,
                        height: cell
                    ))
                    start = nil
                }
            }
        }
        return path
    }
}

/// logo 那堆營火。inks 有給就照色碼上色；沒給是鎖定畫面的單色，照 WidgetTokens.monoLevels 的濃淡。
/// 純裝飾，讀屏略過。
struct WidgetFire: View {
    var cell: CGFloat
    var inks: [String: WidgetTint]?

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let rows = LogoFireGrid.lit
        let side = WidgetGridMath.snapped(cell, scale: displayScale)
        ZStack {
            ForEach(WidgetGridMath.keys(rows), id: \.self) { key in
                WidgetCells(rows: rows, keys: [key])
                    .fill(tone(key), style: FillStyle(antialiased: false))
            }
        }
        .frame(
            width: CGFloat(WidgetGridMath.width(rows)) * side,
            height: CGFloat(rows.count) * side
        )
        .accessibilityHidden(true)
    }

    private func tone(_ key: Character) -> Color {
        if let inks {
            return inks[String(key)]?.color ?? .clear
        }
        return Color.primary.opacity(WidgetTokens.monoLevels[key] ?? 0)
    }
}

/// 點陣數字（字形跟 app 的 PixelDigits 同一份）。多大由 cell 決定，不跟系統字級放大。
/// 讀屏由整張小工具念一句，這裡不另外念。
struct WidgetDigits: View {
    var text: String
    var cell: CGFloat
    var color: Color

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let rows = WidgetGridMath.digitRows(text)
        let side = WidgetGridMath.snapped(cell, scale: displayScale)
        WidgetCells(rows: rows, keys: ["#"])
            .fill(color, style: FillStyle(antialiased: false))
            .frame(
                width: CGFloat(WidgetGridMath.width(rows)) * side,
                height: CGFloat(rows.count) * side
            )
    }
}

/// 點陣數字，後面接一個字（「分」）；unit 是空的就只有數字。
struct WidgetCount: View {
    var digits: String
    var unit: String
    var cell: CGFloat
    var color: Color

    var body: some View {
        HStack(alignment: .bottom, spacing: WidgetTokens.unitGap) {
            WidgetDigits(text: digits, cell: cell, color: color)
            if !unit.isEmpty {
                Text(unit)
                    .font(WidgetTokens.unit)
                    .foregroundStyle(color)
                    .lineLimit(1)
            }
        }
    }
}

/// 進度條：走過的、還沒走的；line 有給就外面一圈框。
struct WidgetBar: View {
    var part: Double
    var fill: Color
    var track: Color
    var line: Color?
    var tall: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                track
                fill.frame(width: proxy.size.width * min(1, max(0, part)))
            }
        }
        .frame(height: tall)
        .overlay {
            if let line {
                Rectangle().strokeBorder(line, lineWidth: WidgetTokens.barLine)
            }
        }
        .accessibilityHidden(true)
    }
}
