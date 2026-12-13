import Charts
import SwiftUI

/// 分析第一張用哪種圖。這支手機的畫面偏好，存在 UserDefaults，不進存檔、不跟 iCloud 同步。
/// rawValue 就是存在手機上的字，改了會忘記她選過的。
enum StatsChart: String {
    case bars, donut

    static let storageKey = "statsChart"
}

/// 番茄架的分析：一張回答一題，標題就是那一題（.analytics/06-三層結構.md 的細查層）。
/// 第一張「這段時間花在哪」：右上切長條或圓餅。長條每個標籤一條橫條；圓餅一個標籤一塊，下面每個標籤一列當圖例。
/// 最下面一行專注多久、收了幾顆。換這週、這個月與 ‹ 這一段 › 的那排（footer）在最上面（12-13 番茄架改版的頁首）。
/// 12-13 分析頁重做撤回（多米看比較稿後決定回到 11-26 版），內容照 11-26 版。
/// 第二張「這兩週記了什麼、作廢的原因」：固定看最近 14 天，兩句計數，下面一顆一段。
/// 只陳述：不跟上一段比、沒有百分比、沒有紅字。數字都是 Core 算的，這裡只畫。
struct StatsPanel<Footer: View>: View {
    var state: AppState
    var range: StatsRange
    /// 這一段裡的任一天
    var selected: String
    /// 這一段叫什麼：「這週」「這個月」，或某一段的名字
    var period: String
    /// 換這週、這個月與前後翻的那排
    @ViewBuilder var footer: Footer

    @AppStorage(StatsChart.storageKey) private var chart = StatsChart.bars

    private let charts = [
        SegmentOption(value: StatsChart.bars, label: Words.chartBars),
        SegmentOption(value: StatsChart.donut, label: Words.chartDonut),
    ]

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            footer
            whereCard(Stats.stats(state, keys: Stats.rangeDays(range, selected: selected)))
            jotCard(Insights.jotTally(state, now: TimeText.nowMillis()))
        }
        .padding(.top, Tokens.Layout.section)
    }

    /// 第一張：這段時間花在哪幾種事上。這段沒有番茄就沒有切換：沒有東西可以換著看。
    private func whereCard(_ result: StatsResult) -> some View {
        let longest = max(1, result.tags.map(\.minutes).max() ?? 1)
        return VStack(alignment: .leading, spacing: Tokens.Space.m) {
            HStack(spacing: Tokens.Space.s) {
                StatsTitle(text: Words.whereTitle(period))
                if !result.tags.isEmpty {
                    Spacer(minLength: Tokens.Space.s)
                    Segmented(options: charts, value: chart, small: true) { chart = $0 }
                        .fixedSize()
                }
            }
            if result.tags.isEmpty {
                StatsNote(text: Words.statsEmpty)
            } else {
                if chart == .donut {
                    StatsDonut(tags: result.tags, minutes: result.minutes)
                }
                ForEach(result.tags, id: \.type.id) { tag in
                    tagRow(tag, longest: chart == .bars ? longest : nil)
                }
                let fact = Words.focusFact(period, minutes: result.minutes, beans: result.beans)
                StatsNote(text: fact)
                    .modifier(NumberChange(value: fact))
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
                TomatoView(color: tag.type.color, size: Tokens.Shape.blockIcon * 1.5)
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
                        .fill(Tokens.Tomato.fill(tag.type.color))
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

    /// 第二張：計時中記了幾筆、作廢各是什麼原因，下面列出每一顆。
    /// 不到門檻只講總數、不分種類；清單照樣列，她點進來就是想看。
    private func jotCard(_ tally: JotTally) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            StatsTitle(text: Words.jotTitle)
            if tally.items.isEmpty {
                StatsNote(text: Words.jotNothing)
            }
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

/// 圓餅（甜甜圈）：一個標籤一塊，大小是專注時間，由多到少從正上方順時針排；中間空心寫這段總共多久。
/// 不寫百分比：小樣本的幾成會被讀成結論（.analytics/06-三層結構.md 不做「各標籤占幾成」）。
/// 中間那句用次要的小字：專注時間是護欄，不放大。下面那行事實已經念了總數，讀屏不念中間。
struct StatsDonut: View {
    var tags: [StatsTag]
    var minutes: Double

    private var hole: CGFloat {
        Tokens.Donut.size - Tokens.Donut.ring * 2
    }

    var body: some View {
        Chart(tags, id: \.type.id) { tag in
            SectorMark(
                angle: .value(Words.chartDonut, tag.minutes),
                innerRadius: .fixed(hole / 2),
                // 只有一塊時不留縫，不然正上方會缺一口
                angularInset: tags.count > 1 ? Tokens.Donut.gap : 0
            )
            .foregroundStyle(Tokens.Tomato.fill(tag.type.color))
            .accessibilityLabel(tag.shownName)
            .accessibilityValue(tag.amount)
        }
        .frame(width: Tokens.Donut.size, height: Tokens.Donut.size)
        .overlay {
            Text(Words.duration(minutes))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Donut.shrink)
                .frame(width: hole - Tokens.Space.m * 2)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 長條那一列與圓餅那一塊共用的字：刪掉的標籤註明（已刪除）；右邊多久與幾顆。
private extension StatsTag {
    var shownName: String {
        removed ? Words.removedName(type.name) : type.name
    }

    var amount: String {
        Words.tagAmount(minutes, beans: beans)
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

/// 分析卡片裡次要的一行：配角的事實、資料還沒有時那一句。
struct StatsNote: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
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

/// 分析裡的白卡。
struct StatsCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Tokens.Space.card)
            .background(
                Tokens.Colors.card,
                in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
            )
    }
}
