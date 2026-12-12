import SwiftUI

/// 第 3 張「哪個時段比較做得完？」：四列橫條同一條基線，收下實心、作廢接在後面空心。
struct SlotCard: View {
    var result: SlotResult

    private let legend = [
        LegendItem(mark: .solid, label: Words.legendKept),
        LegendItem(mark: .hollow, label: Words.legendVoided),
    ]

    var body: some View {
        let scale = max(1, result.slots.map(\.total).max() ?? 1)
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.slotTitle)
            StatsAnswer(text: Words.slotAnswer(result))
            ChartLegend(items: legend)
            ForEach(result.slots.indices, id: \.self) { index in
                slotRow(index, scale: scale)
            }
        }
        .modifier(StatsCard())
    }

    /// 一個時段：左邊名字與鐘點、中間橫條、右邊幾顆。
    private func slotRow(_ index: Int, scale: Int) -> some View {
        let slot = result.slots[index]
        let name = Words.slotNames[index]
        let amount = Words.slotAmount(slot)
        return HStack(spacing: Tokens.Space.s) {
            VStack(alignment: .leading, spacing: .zero) {
                Text(name)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Text(Words.slotHours[index])
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .font(Tokens.Fonts.caption)
            .frame(width: Tokens.Analysis.slotName, alignment: .leading)
            SplitBar(
                pieces: [
                    BarPiece(mark: .solid, amount: slot.beans),
                    BarPiece(mark: .hollow, amount: slot.voids),
                ],
                scale: scale
            )
            Text(amount)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: Tokens.Analysis.slotValue, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name)，\(amount)")
    }
}

/// 第 4 張「作廢的番茄，停在哪裡？」：第一行、時間軸上的點、原因與記一筆兩行，最下面看每一顆。
struct StopCard: View {
    var result: StopResult
    var summary: RecentSummary
    /// 現在每個標籤的長度（時間軸的刻度）
    var lens: [Int]
    var onList: () -> Void

    var body: some View {
        let fresh = summary.usedDays != nil
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.stopTitle)
            StatsAnswer(
                text: Words.stopAnswer(result, fresh: fresh, firstWeek: summary.firstWeek)
            )
            if result.voids > 0 {
                StopDots(result: result, lens: lens)
            }
            if let line = Words.stopReasons(result.tally) {
                StatsNote(text: line)
            }
            if let line = Words.stopJots(result.tally) {
                StatsNote(text: line)
            }
            if !result.tally.items.isEmpty {
                TextButton(label: Words.seeEach, flush: true, a11yLabel: Words.seeEachA11y) {
                    onList()
                }
            }
        }
        .modifier(StatsCard())
    }
}

/// 第 5 張「每個標籤現在的長度，撐得住嗎？」：每個標籤一條分段橫條（響了就收、延長、提早做完、作廢），
/// 下面一行計數，右邊「改長度」打開那個標籤的編輯半頁。系統不替她選長度。
struct LengthCard: View {
    var rows: [LengthRow]
    var onEdit: (String) -> Void

    private let legend = [
        LegendItem(mark: .solid, label: Words.outcomeBell),
        LegendItem(mark: .hatch, label: Words.outcomeFlow),
        LegendItem(mark: .grey, label: Words.outcomeEarly),
        LegendItem(mark: .hollow, label: Words.outcomeVoid),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.lengthTitle)
            if let line = Words.lengthLeadLine(Analysis.lengthLead(rows)) {
                StatsAnswer(text: line)
            }
            if rows.isEmpty {
                StatsNote(text: Words.lengthNone)
            }
            if rows.contains(where: \.enough) {
                ChartLegend(items: legend)
            }
            ForEach(rows, id: \.type.id) { row in
                lengthRow(row)
            }
        }
        .modifier(StatsCard())
    }

    private func lengthRow(_ row: LengthRow) -> some View {
        let outcome = row.outcome
        return VStack(alignment: .leading, spacing: Tokens.Space.s) {
            Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
            HStack(spacing: Tokens.Space.s) {
                TomatoView(color: row.type.color, size: Tokens.Analysis.tomato)
                Text(Words.tagLabel(row.type))
                    .font(Tokens.Fonts.sub)
                    .fontWeight(.medium)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: Tokens.Space.s)
                ChipButton(
                    label: Words.editLength,
                    a11yLabel: Words.editLengthA11y(row.type.name)
                ) {
                    onEdit(row.type.id)
                }
            }
            if row.enough {
                SplitBar(
                    pieces: [
                        BarPiece(mark: .solid, amount: outcome.onBell),
                        BarPiece(mark: .hatch, amount: outcome.flowed),
                        BarPiece(mark: .grey, amount: outcome.doneEarly),
                        BarPiece(mark: .hollow, amount: outcome.voidMinutes.count),
                    ],
                    scale: outcome.total
                )
            }
            StatsNote(
                text: row.enough
                    ? Words.lengthCounts(outcome)
                    : Words.lengthWait(row.type, outcome: outcome)
            )
        }
    }
}

/// 卡片裡的小膠囊鈕（改長度）：產品色的字、淡產品色底。膠囊看起來小，點得到的範圍照樣是手指那麼大。
struct ChipButton: View {
    var label: String
    var a11yLabel: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Fonts.chipSmall)
                .foregroundStyle(Tokens.Colors.accentText)
                .padding(.horizontal, Tokens.Space.m)
                .frame(height: Tokens.Analysis.chip)
                .background(Tokens.Colors.soft, in: Capsule())
                .frame(minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(a11yLabel)
    }
}
