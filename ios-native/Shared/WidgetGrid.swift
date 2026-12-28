import SwiftUI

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
