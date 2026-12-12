import SwiftUI

/// 第 4 張的圖：一條時間軸，每一筆作廢一個空心點，停在同一格的往上疊；
/// 前 10 分鐘那段淡色底、上面寫「前 10 分鐘」。點不分標籤顏色（分了就變交叉）。
/// 讀屏略過：第一行與看每一顆已經念了停在哪。
struct StopDots: View {
    var result: StopResult
    /// 現在每個標籤的長度：刻度除了 0、10 分、全長，再標這幾個（放得下才標）
    var lens: [Int]

    private var dot: CGFloat {
        result.columns.count > Params.Analysis.stopRoomyColumns
            ? Tokens.Analysis.dotWide
            : Tokens.Analysis.dot
    }

    /// 最高那格疊幾層（含「+幾」那一層）
    private var rows: Int {
        max(1, min(result.columns.max() ?? 0, Params.Analysis.stopRows))
    }

    private var plotHeight: CGFloat {
        CGFloat(rows) * (dot + Tokens.Analysis.dotGap) + Tokens.Analysis.bandTop
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            HStack(alignment: .bottom, spacing: .zero) {
                ForEach(result.columns.indices, id: \.self) { index in
                    column(result.columns[index])
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: plotHeight, alignment: .bottom)
            .background(alignment: .leading) { early }
            .overlay(alignment: .bottom) {
                Tokens.Colors.textTertiary.frame(height: Tokens.Shape.hairline)
            }
            axis
        }
        .accessibilityHidden(true)
    }

    /// 一格：由下往上疊空心點；疊不下時最上面那層寫「+幾」。
    private func column(_ count: Int) -> some View {
        let crowded = count > rows
        let shown = crowded ? rows - 1 : count
        return VStack(spacing: Tokens.Analysis.dotGap) {
            if crowded {
                Text(Words.moreDots(count - shown))
                    .font(Tokens.Fonts.tab)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .fixedSize()
            }
            ForEach(0 ..< shown, id: \.self) { _ in
                Circle()
                    .strokeBorder(Tokens.Colors.textPrimary, lineWidth: Tokens.Analysis.stroke)
                    .frame(width: dot, height: dot)
            }
        }
        .padding(.bottom, Tokens.Analysis.dotGap)
    }

    /// 前 10 分鐘那段淡色底。
    private var early: some View {
        GeometryReader { proxy in
            let share = CGFloat(Params.Analysis.earlyMinutes) / CGFloat(max(1, result.span))
            RoundedRectangle(cornerRadius: Tokens.Analysis.bandRadius)
                .fill(Tokens.Colors.fillButton)
                .frame(width: proxy.size.width * min(1, share))
                .overlay(alignment: .topLeading) {
                    Text(Words.earlyTag)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .fixedSize()
                        .padding(.leading, Tokens.Space.xs)
                        .padding(.top, Tokens.Analysis.labelGap)
                }
        }
    }

    /// 刻度：0、10 分、現在的標籤長度、全長。太擠的跳過。
    private var marks: [Int] {
        let span = result.span
        let room = max(1, span / Params.Analysis.axisSpread)
        var picked = [0]
        let middle = ([Params.Analysis.earlyMinutes] + lens.sorted()).filter { $0 < span - room }
        for minute in middle where minute - (picked.last ?? 0) >= room {
            picked.append(minute)
        }
        return picked + [span]
    }

    private var axis: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let edge = Tokens.Analysis.axisEdge
            ForEach(marks, id: \.self) { minute in
                let spot = width * CGFloat(minute) / CGFloat(max(1, result.span))
                Text(Words.axisMinutes(minute))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .fixedSize()
                    .position(
                        x: min(max(spot, edge), width - edge),
                        y: Tokens.Analysis.axisHeight / 2
                    )
            }
        }
        .frame(height: Tokens.Analysis.axisHeight)
    }
}
