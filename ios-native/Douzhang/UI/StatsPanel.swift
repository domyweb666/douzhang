import Charts
import SwiftUI

/// 分析第二張用哪種圖。這支手機的畫面偏好，存在 UserDefaults，不進存檔、不跟 iCloud 同步。
/// rawValue 就是存在手機上的字，改了會忘記她選過的。
enum StatsChart: String {
    case bars, donut

    static let storageKey = "statsChart"
}

/// 分析頁打開的半頁：看每一顆、改某個標籤的長度。
enum StatsSheet: Identifiable {
    case each
    case length(String)

    var id: String {
        switch self {
        case .each: "each"
        case let .length(typeId): "length-" + typeId
        }
    }
}

/// 番茄架的分析（.analytics/2026-12-13-分析頁重做.md，比較稿 A 版）：一頁捲到底，一張卡一題，標題是問題、第一行是答案。
/// 最上面是換週／月與 ‹ 這一段 ›（footer，由外面給）。上半段跟著這一段：
/// 1 這週跟上週比、2 這週時間花在哪。下半段固定看最近四週，不跟 ‹ › 換段：
/// 3 哪個時段比較做得完、4 作廢停在哪裡、5 每個標籤的長度撐不撐得住。
/// 只陳述、不評好壞：沒有百分比、箭頭、紅綠、分數。數字都是 Core 算的（Analysis、Stats、Insights），這裡只畫。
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
    @State private var sheet: StatsSheet?

    var body: some View {
        let now = TimeText.nowMillis()
        let recent = Analysis.recent(state, now: now)
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            footer
            CompareCard(
                result: Analysis.compare(state, range: range, selected: selected, now: now),
                period: period
            )
            WhereCard(
                result: Stats.stats(state, keys: Stats.rangeDays(range, selected: selected)),
                period: period,
                chart: $chart
            )
            RecentHead(summary: recent)
            if recent.beans + recent.voids == 0 {
                StatsNote(text: Words.recentNothing).modifier(StatsCard())
            } else {
                SlotCard(result: Analysis.slots(state, now: now))
                StopCard(
                    result: Analysis.stops(state, now: now),
                    summary: recent,
                    lens: state.settings.types.map { Int($0.len.rounded()) }
                ) {
                    sheet = .each
                }
                LengthCard(rows: Analysis.lengthRows(state, now: now)) { typeId in
                    sheet = .length(typeId)
                }
            }
        }
        .padding(.top, Tokens.Layout.section)
        .sheet(item: $sheet) { which in
            switch which {
            case .each:
                EachSheet(state: state, items: Insights.jotTally(state, now: now).items)
            case let .length(typeId):
                LengthEditSheet(typeId: typeId) { sheet = nil }
            }
        }
    }
}

/// 看每一顆：最近四週記過一筆的番茄、每一筆作廢，新的在上面（原本第二張卡下面那串清單）。
struct EachSheet: View {
    var state: AppState
    var items: [JotItem]

    var body: some View {
        SheetCard(title: Words.eachTitle) {
            VStack(alignment: .leading, spacing: Tokens.Space.m) {
                ForEach(Array(items.enumerated()), id: \.offset) { entry in
                    let item = entry.element
                    JotRow(item: item, name: Machine.typeOf(state, item.typeId).name)
                }
            }
        }
    }
}

/// 改長度：打開跟設定頁同一個標籤編輯半頁（TagEditor），改了立刻存。標籤剛好被刪了就什麼都不畫。
struct LengthEditSheet: View {
    @Environment(AppModel.self) private var model
    var typeId: String
    var onClose: () -> Void

    var body: some View {
        let types = model.state.settings.types
        if let type = types.first(where: { $0.id == typeId }) {
            TagEditor(type: type, canDelete: types.count > 1, onClose: onClose)
        }
    }
}

/// 圓餅（甜甜圈）：一個標籤一塊，大小是專注時間，由多到少從正上方順時針排；中間空心寫這段總共多久。
/// 不寫百分比：小樣本的幾成會被讀成結論（.analytics/06-三層結構.md 不做「各標籤占幾成」）。
/// 中間那句用次要的小字：專注時間是護欄，不放大。第 1 張已經念了總數，讀屏不念中間。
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
            .foregroundStyle(Tokens.Tomato.body(tag.type.color).color)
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

/// 分析卡片的第一行：那一題的答案。
struct StatsAnswer: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 分析卡片裡次要的一行：配角的事實、平常的範圍、資料還不夠時那一句。
struct StatsNote: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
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
