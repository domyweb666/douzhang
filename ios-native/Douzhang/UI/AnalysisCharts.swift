import SwiftUI

/// 分析圖的四種畫法，全頁同一套、灰階也分得出來：收下與響了就收是實心、作廢是空心、
/// 延長是斜線、提早做完是灰。不用顏色評好壞（.analytics/2026-12-13-分析頁重做.md「圖的規則」）。
enum ChartMark: Hashable {
    case solid, hollow, hatch, grey
}

/// 一段：照 mark 畫。
struct MarkPiece: View {
    var mark: ChartMark
    var radius = Tokens.Analysis.pieceRadius

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        let ink = Tokens.Colors.textPrimary
        switch mark {
        case .solid:
            shape.fill(ink)
        case .grey:
            shape.fill(Tokens.Colors.textTertiary)
        case .hollow:
            shape.fill(Tokens.Colors.card)
                .overlay { shape.strokeBorder(ink, lineWidth: Tokens.Analysis.stroke) }
        case .hatch:
            HatchLines(ink: ink)
                .clipShape(shape)
                .overlay { shape.strokeBorder(ink, lineWidth: Tokens.Analysis.stroke) }
        }
    }
}

/// 斜線底。顏色由外面傳進來：畫的時候才讀主題色，換主題不會跟著重畫。
struct HatchLines: View {
    var ink: Color

    var body: some View {
        Canvas { context, size in
            var path = Path()
            var start = -size.height
            while start < size.width {
                path.move(to: CGPoint(x: start, y: size.height))
                path.addLine(to: CGPoint(x: start + size.height, y: 0))
                start += Tokens.Analysis.hatchStep
            }
            context.stroke(path, with: .color(ink), lineWidth: Tokens.Analysis.hatchLine)
        }
        .background(Tokens.Colors.card)
    }
}

/// 圖例的一項。
struct LegendItem: Hashable {
    var mark: ChartMark
    var label: String
}

/// 圖例：一排放得下就一排，放不下（字放大時）改成一項一行。讀屏略過：每一列的字已經念了。
struct ChartLegend: View {
    var items: [LegendItem]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Tokens.Space.m) { entries }
            VStack(alignment: .leading, spacing: Tokens.Space.xs) { entries }
        }
        .accessibilityHidden(true)
    }

    private var entries: some View {
        ForEach(items, id: \.self) { item in
            HStack(spacing: Tokens.Space.xs) {
                MarkPiece(mark: item.mark, radius: Tokens.Analysis.swatchRadius)
                    .frame(width: Tokens.Analysis.swatch, height: Tokens.Analysis.swatch)
                Text(item.label)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .fixedSize()
            }
        }
    }
}

/// 一條裡的一段：畫法與幾顆。
struct BarPiece: Hashable {
    var mark: ChartMark
    var amount: Int
}

/// 一條分段橫條：每一段的長度是 count ÷ scale，從左邊開始，段與段之間留縫。0 的段不畫。
struct SplitBar: View {
    var pieces: [BarPiece]
    var scale: Int

    var body: some View {
        GeometryReader { proxy in
            let shown = pieces.filter { $0.amount > 0 }
            let seams = Tokens.Analysis.seam * CGFloat(max(0, shown.count - 1))
            let room = max(0, proxy.size.width - seams)
            HStack(spacing: Tokens.Analysis.seam) {
                ForEach(Array(shown.enumerated()), id: \.offset) { entry in
                    let share = CGFloat(entry.element.amount) / CGFloat(max(1, scale))
                    MarkPiece(mark: entry.element.mark)
                        .frame(width: max(Tokens.Analysis.seam, room * share))
                }
            }
        }
        .frame(height: Tokens.Analysis.bar)
        .accessibilityHidden(true)
    }
}

/// 第 1 張的一條：上面一排名字與多久，下面橫條。
struct CompareBar: Identifiable {
    var label: String
    var minutes: Double
    var mark: ChartMark

    var id: String {
        label
    }
}

/// 第 1 張的比較圖：兩條同一條基線、從 0 開始，這段實心、上一段空心；
/// 平常的範圍是同一條底上的淡色一段，上面直接寫「平常」（白菜 I9 的改法）。
struct CompareBars: View {
    var bars: [CompareBar]
    var usual: ClosedRange<Double>?

    private var scale: Double {
        max(1, (bars.map(\.minutes) + [usual?.upperBound ?? 0]).max() ?? 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Analysis.rowGap) {
            ForEach(bars) { bar in
                VStack(alignment: .leading, spacing: Tokens.Analysis.labelGap) {
                    HStack(spacing: Tokens.Space.s) {
                        Text(bar.label)
                            .foregroundStyle(Tokens.Colors.textSecondary)
                        Spacer(minLength: Tokens.Space.s)
                        Text(Words.duration(bar.minutes))
                            .fontWeight(.semibold)
                            .foregroundStyle(Tokens.Colors.textPrimary)
                    }
                    .font(Tokens.Fonts.caption)
                    GeometryReader { proxy in
                        MarkPiece(mark: bar.mark, radius: Tokens.Analysis.barRadius)
                            .frame(width: length(bar.minutes, room: proxy.size.width))
                    }
                    .frame(height: Tokens.Analysis.bar)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.top, usual == nil ? .zero : Tokens.Analysis.bandTop)
        .background { band }
    }

    /// 再短也留一個條那麼高的寬，才看得到有一條。
    private func length(_ minutes: Double, room: CGFloat) -> CGFloat {
        max(Tokens.Analysis.bar, room * CGFloat(minutes / scale))
    }

    /// 平常那段淡色底：跟橫條同一把尺。
    @ViewBuilder private var band: some View {
        if let usual {
            GeometryReader { proxy in
                let unit = proxy.size.width / CGFloat(scale)
                let wide = unit * CGFloat(usual.upperBound - usual.lowerBound)
                RoundedRectangle(cornerRadius: Tokens.Analysis.bandRadius)
                    .fill(Tokens.Colors.fillButton)
                    .frame(width: max(Tokens.Analysis.bandMin, wide))
                    .overlay(alignment: .topLeading) {
                        Text(Words.usualTag)
                            .font(Tokens.Fonts.caption)
                            .foregroundStyle(Tokens.Colors.textSecondary)
                            .fixedSize()
                            .padding(.leading, Tokens.Space.xs)
                            .padding(.top, Tokens.Analysis.labelGap)
                    }
                    .offset(x: unit * CGFloat(usual.lowerBound))
            }
            .accessibilityHidden(true)
        }
    }
}
