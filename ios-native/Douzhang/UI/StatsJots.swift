import SwiftUI

/// 分析最下面那張「這兩週記了什麼、作廢的原因」（11-26 版的第二張，cb93fee 那版的長相）。
/// 固定看最近兩週（Params.Insight.jotDays），不跟週／月與 ‹ 這一段 › 走；兩週都沒記錄時呼叫端不放這張。
/// 不到門檻只講總數、不分種類；清單照樣列，她點進來就是想看。數字是 Core/Insights.swift 算的，這裡只畫。
struct StatsJotCard: View {
    /// 清單上每顆的標籤名字要看整份設定（刪掉的標籤照存檔裡的名字）
    var state: AppState
    var tally: JotTally

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.jotTitle)
            if tally.jots > 0 {
                StatsFact(text: Words.jotSum(tally))
            }
            if tally.voids > 0 {
                StatsFact(text: Words.voidSum(tally))
            }
            ForEach(Array(tally.items.enumerated()), id: \.offset) { entry in
                let item = entry.element
                JotRow(item: item, name: Machine.typeOf(state, item.typeId).name)
            }
        }
        .modifier(StatsCard())
    }
}

/// 分析卡片的標題：就是那一題。
struct StatsTitle: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.bodyStrong)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// 分析卡片裡的一句計數。
struct StatsFact: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 清單上的一顆：星期幾、幾點開始、哪個標籤；下面是這顆記的每一筆，作廢的再多一行。
struct JotRow: View {
    var item: JotItem
    var name: String

    private var lines: [String] {
        var all = Words.jotLines(.notes, item.notes) + Words.jotLines(.pings, item.pings)
        if let entry = item.voided {
            all.append(Words.voidLine(minute: entry.minute, reason: entry.reason, text: entry.text))
        }
        return all
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            Tokens.Colors.separator
                .frame(height: Tokens.Shape.hairline)
                .padding(.bottom, Tokens.Space.xs)
            Text(Words.jotItemTitle(dayKey: item.dayKey, start: item.start, name: name))
                .font(Tokens.Fonts.chip)
                .foregroundStyle(Tokens.Colors.textPrimary)
            ForEach(Array(lines.enumerated()), id: \.offset) { line in
                Text(line.element)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
