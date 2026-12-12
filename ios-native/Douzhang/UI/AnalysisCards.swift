import SwiftUI

/// 第 1 張「這週跟上週比起來呢？」：第一行是答案，下面兩條橫條（這段實心、上一段空心、平常淡色底），
/// 再下面收下、作廢兩格，最後一行平常的範圍。只並列數字：沒有百分比、箭頭、紅綠。
struct CompareCard: View {
    var result: CompareResult
    var period: String

    private var bars: [CompareBar] {
        var all = [
            CompareBar(
                label: Words.compareNowLabel(result, period: period),
                minutes: result.current.minutes,
                mark: .solid
            ),
        ]
        if let label = Words.comparePastLabel(result), let previous = result.previous {
            all.append(CompareBar(label: label, minutes: previous.minutes, mark: .hollow))
        }
        return all
    }

    var body: some View {
        let answer = Words.compareAnswer(result, period: period)
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.compareTitle(result, period: period))
            StatsAnswer(text: answer)
                .modifier(NumberChange(value: answer))
            if result.current.beans > 0 {
                CompareBars(bars: bars, usual: result.usual)
                facts
                if let note = Words.compareNote(result) {
                    StatsNote(text: note)
                }
            }
        }
        .modifier(StatsCard())
    }

    /// 收下、作廢兩格：大數字是這一段，下面小字是上一段。
    private var facts: some View {
        HStack(alignment: .top, spacing: Tokens.Space.m) {
            FactCell(
                title: Words.factKept,
                value: Words.factCount(result.current.beans),
                note: Words.factKeptNote(result)
            )
            FactCell(
                title: Words.factVoided,
                value: Words.factCount(result.current.voids),
                note: Words.factVoidNote(result)
            )
        }
        .padding(.top, Tokens.Space.m)
        .overlay(alignment: .top) {
            Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
        }
    }
}

/// 第 1 張下面的一格：小標、大數字、小字。
struct FactCell: View {
    var title: String
    var value: String
    var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            Text(title)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
            Text(value)
                .font(Tokens.Fonts.title3)
                .fontWeight(.bold)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .modifier(NumberChange(value: value))
            if let note {
                Text(note)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// 第 2 張「這週時間花在哪？」：第一行講前兩名；右上切長條或圓餅。
/// 長條每個標籤一條（標籤色，旁邊有名字）；圓餅一個標籤一塊，下面每個標籤一列當圖例。
struct WhereCard: View {
    var result: StatsResult
    var period: String
    @Binding var chart: StatsChart

    private let charts = [
        SegmentOption(value: StatsChart.bars, label: Words.chartBars),
        SegmentOption(value: StatsChart.donut, label: Words.chartDonut),
    ]

    var body: some View {
        let longest = max(1, result.tags.map(\.minutes).max() ?? 1)
        let answer = Words.whereAnswer(result.tags)
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            HStack(spacing: Tokens.Space.s) {
                StatsTitle(text: Words.whereQuestion(period))
                if !result.tags.isEmpty {
                    Spacer(minLength: Tokens.Space.s)
                    Segmented(options: charts, value: chart, small: true) { chart = $0 }
                        .fixedSize()
                }
            }
            StatsAnswer(text: answer)
                .modifier(NumberChange(value: answer))
            if chart == .donut, !result.tags.isEmpty {
                StatsDonut(tags: result.tags, minutes: result.minutes)
            }
            ForEach(result.tags, id: \.type.id) { tag in
                tagRow(tag, longest: chart == .bars ? longest : nil)
            }
        }
        .modifier(StatsCard())
    }

    /// 一個標籤一列：小番茄、名字、右邊多久與幾顆；長條時下面一條橫條，圓餅時這列就是圖例（longest 是 nil）。
    /// 橫條的長度是專注時間，都從左邊開始，最長的那條頂到底；沒有底條（不是要填滿的進度）。
    private func tagRow(_ tag: StatsTag, longest: Double?) -> some View {
        let name = tag.shownName
        let amount = tag.amount
        return VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            HStack(spacing: Tokens.Space.s) {
                TomatoView(color: tag.type.color, size: Tokens.Analysis.tomato)
                Text(name)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: Tokens.Space.s)
                Text(amount)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            if let longest {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Tokens.Tomato.body(tag.type.color).color)
                        .frame(width: barWidth(tag.minutes / longest, room: proxy.size.width))
                }
                .frame(height: Tokens.Rack.statsShare)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name)，\(amount)")
        // 圓餅時每一塊自己念一樣的字，圖例再念一次就重複了
        .accessibilityHidden(longest == nil)
    }

    /// 再短也留一個圓點那麼寬，才看得到是哪個顏色。
    private func barWidth(_ share: Double, room: CGFloat) -> CGFloat {
        max(Tokens.Rack.statsShare, room * CGFloat(share))
    }
}

/// 下半段的小標：「最近四週」，下面一行從哪天到哪天、收下幾顆、作廢幾顆。
/// 下半段固定看最近四週，不跟 ‹ › 換段，所以這行要講清楚是哪一段。
struct RecentHead: View {
    var summary: RecentSummary

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            Text(Words.recentTitle)
                .font(Tokens.Fonts.title3)
                .fontWeight(.bold)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(Words.recentLine(summary))
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Tokens.Space.m)
        .padding(.horizontal, Tokens.Space.xs)
    }
}
