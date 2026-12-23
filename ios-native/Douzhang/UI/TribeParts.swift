import SwiftUI

/// 日記裡的卡（這個檔還有精怪、神諭、發生過的事，最下面是半頁也用的進度條與一句話的卡）。
/// 這張是一共專注多久，下面一行離下一個時代還多久；已經是最後一個就寫中性的那一句，不寫還差多少。
struct TribeTotalCard: View {
    var snapshot: TribeSnapshot

    private var ahead: String {
        guard let next = snapshot.era.next, let hours = snapshot.hoursToNextEra else {
            return WordsTribe.eraLast
        }
        return WordsTribe.eraAhead(next, hours: hours)
    }

    var body: some View {
        SettingsSection {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTribeUI.total(hours: snapshot.totalHours))
                    .font(Tokens.Fonts.section)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Text(ahead)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Tokens.Layout.cardPad)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }
}

/// 精怪：一種一張小卡。還沒出現過的不畫，兩種都沒有就整區不畫。
/// 出沒中寫撐過幾次；村民學會之後換成那個儀式，點了看建議卡全文。
struct TribeSpiritCards: View {
    var spirits: [TribeSpirit]
    /// 這張建議卡還沒打開看過
    var isNew: (TribeSpiritKind) -> Bool
    var onOpen: (TribeSpirit) -> Void

    var body: some View {
        let shown = spirits.filter { $0.learned || $0.count >= 1 }
        if !shown.isEmpty {
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                Text(WordsTribeUI.spiritsTitle)
                    .font(Tokens.Fonts.title3)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(shown) { spirit in
                    if spirit.learned {
                        learned(spirit)
                    } else {
                        wandering(spirit)
                    }
                }
            }
        }
    }

    private func wandering(_ spirit: TribeSpirit) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(WordsTribe.spiritName(spirit.kind))
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
            Text(WordsTribeUI.spiritLine(spirit))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
        }
        .modifier(TribeCardLook())
        .accessibilityElement(children: .combine)
    }

    private func learned(_ spirit: TribeSpirit) -> some View {
        let fresh = isNew(spirit.kind)
        return Button {
            onOpen(spirit)
        } label: {
            HStack(spacing: Tokens.Layout.item) {
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribe.ritualLearned(spirit.kind))
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(WordsTribeUI.cardOpen)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.accentText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if fresh {
                    TribeNewTag()
                }
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Colors.textTertiary)
            }
            .modifier(TribeCardLook())
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(WordsTribe.ritualLearned(spirit.kind))
        .accessibilityValue(fresh ? WordsTribeUI.fresh : "")
        .accessibilityHint(WordsTribeUI.cardOpen)
    }
}

/// 神諭：上一個完整的週。標題只寫「神諭」，是哪一週寫在卡片裡第一行。
struct TribeOracleCard: View {
    var oracle: TribeOracle
    var isNew: Bool

    var body: some View {
        SettingsSection(title: WordsTribeUI.oracleTitle) {
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                HStack(spacing: Tokens.Layout.item) {
                    Text(WordsTribe.oracleWeek(oracle))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                    if isNew {
                        TribeNewTag()
                    }
                }
                ForEach(WordsTribe.oracleLines(oracle), id: \.self) { line in
                    Text(line)
                        .font(Tokens.Fonts.body)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Tokens.Layout.cardPad)
            .accessibilityElement(children: .combine)
        }
    }
}

/// 發生過的事的一條：部落的事或帶回來的一樣東西。
struct TribeHistoryEntry: Identifiable, Equatable {
    var id: String
    var time: Millis
    var text: String
}

/// 發生過的事：新的在上，一條一列，前面是日期。村民帶回來的（found）、湊出來的（made）照時刻排進去。還沒有任何一條時一句中性的話。
struct TribeHistory: View {
    var events: [TribeEvent]
    var found: [TripFind: Millis] = [:]
    var made: [MixKind: Millis] = [:]
    /// 據點改建、招待客人、拿到客人的東西
    var deeds: [TripDeed] = []
    @ScaledMetric(relativeTo: .footnote) private var dateWidth = Tokens.TribePage.dateColumn

    var body: some View {
        let entries = TribeHistory.entries(events, found: found, made: made, deeds: deeds)
        SettingsSection(title: WordsTribeUI.historyTitle) {
            if entries.isEmpty {
                Text(WordsTribeUI.historyEmpty)
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Tokens.Layout.cardPad)
            } else {
                ForEach(entries) { entry in
                    if entry.id != entries.first?.id {
                        SettingsDivider()
                    }
                    row(entry)
                }
            }
        }
    }

    /// 四種合在一起，新的在前，一樣最多 historyMax 條。
    static func entries(
        _ events: [TribeEvent],
        found: [TripFind: Millis],
        made: [MixKind: Millis] = [:],
        deeds: [TripDeed] = []
    ) -> [TribeHistoryEntry] {
        let brought = TripFind.all.compactMap { find -> TribeHistoryEntry? in
            guard let time = found[find] else { return nil }
            return TribeHistoryEntry(id: find.id, time: time, text: WordsTrip.history(find))
        }
        let mixed = MixKind.allCases.compactMap { kind -> TribeHistoryEntry? in
            guard let time = made[kind] else { return nil }
            let id = TripItem.made(kind).id
            return TribeHistoryEntry(id: id, time: time, text: WordsTrip.history(kind))
        }
        let rest = events.map { event in
            TribeHistoryEntry(id: event.id, time: event.time, text: WordsTribe.history(event))
        }
        let done = deeds.map { deed in
            TribeHistoryEntry(
                id: TribeHistory.key(deed),
                time: deed.time,
                text: WordsSpend.history(deed)
            )
        }
        let sorted = (brought + mixed + done + rest).stableSorted { -$0.time }
        return Array(sorted.prefix(TribeRule.historyMax))
    }

    /// 同一樣只會發生一次：據點看改到第幾級，客人看第幾位。
    private static func key(_ deed: TripDeed) -> String {
        switch deed {
        case let .raised(spot, level, _): "camp-\(spot.text)-\(level)"
        case let .hosted(guest, _): "host-\(guest.number)"
        case let .brought(guest, _): "goody-\(guest.number)"
        }
    }

    private func row(_ entry: TribeHistoryEntry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
            Text(WordsTribeUI.historyDay(entry.time))
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: dateWidth, alignment: .leading)
            Text(entry.text)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Tokens.Layout.rowPadV)
        .accessibilityElement(children: .combine)
    }
}

/// 精怪小卡的樣子：跟設定頁的白卡同一種底與圓角。
struct TribeCardLook: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Tokens.Layout.cardPad)
            .background(
                Tokens.Colors.card,
                in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
            )
    }
}

/// 進度條：走過的那段是標籤的顏色。讀屏略過（旁邊有字）。
struct TribeBar: View {
    var share: Double
    var color: TomatoColor

    var body: some View {
        Capsule()
            .fill(Tokens.Colors.fillButton)
            .frame(height: Tokens.TribePage.bar)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Tokens.Tomato.fill(color))
                        .frame(width: proxy.size.width * min(max(share, 0), 1))
                }
            }
            .clipShape(Capsule())
            .accessibilityHidden(true)
    }
}

/// 只有一句話的卡。
struct TribeNote: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .modifier(TribeCardLook())
    }
}

/// 還沒看過的神諭、建議卡旁邊那兩個小字。
struct TribeNewTag: View {
    var body: some View {
        Text(WordsTribeUI.fresh)
            .font(Tokens.Fonts.chipSmall)
            .foregroundStyle(Tokens.Colors.accentText)
            .padding(.horizontal, Tokens.Layout.item)
            .padding(.vertical, Tokens.Layout.tight)
            .background(Tokens.Colors.soft, in: Capsule())
    }
}
