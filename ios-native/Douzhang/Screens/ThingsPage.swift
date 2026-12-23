import SwiftUI

/// 他們的東西：待機右上「東西」打開的半頁。點一樣看名字、那句話、怎麼來的；這趟還能湊就有「湊湊看」。
struct ThingsPage: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    @State private var picked: TripItem?
    @State private var isMixing = false

    private var answers: [Int: TripAnswer] {
        trips?.sheet.answers ?? [:]
    }

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            if let shot = desk.trips {
                header(shot)
                if isMixing {
                    MixBoard(shot: shot) { isMixing = false }
                } else {
                    list(shot)
                }
            }
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
        .padding(.top, Tokens.Space.xl)
        .padding(.bottom, Tokens.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Tokens.Colors.card.ignoresSafeArea())
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Tokens.Shape.radiusSheet)
        .haptic(.selection, trigger: picked)
        .onAppear {
            isMixing = LaunchOptions.tripShot == .thingsMix
        }
    }

    private func header(_ shot: TripSnapshot) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.group) {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTrip.thingsTitle(made: shot.made.count))
                    .font(Tokens.Fonts.section)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if !isMixing, !shot.made.isEmpty {
                    Text(WordsTrip.thingsNote)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SoftPill(label: Words.close, a11yLabel: Words.close) { dismiss() }
        }
    }

    @ViewBuilder
    private func list(_ shot: TripSnapshot) -> some View {
        let made = Set(shot.made.keys)
        ScrollView {
            ThingGrid {
                ForEach(shot.items) { item in
                    let isSpent = MixRule.isSpent(item, made: made)
                    ThingCell(
                        item: item,
                        selected: picked == item,
                        faded: isSpent,
                        note: isSpent ? WordsMix.spent : ""
                    ) {
                        picked = item
                    }
                }
            }
            .background(PromptTouches())
        }
        .scrollBounceBehavior(.basedOnSize)
        about(shot)
        if (trips?.triesLeft(shot) ?? 0) > 0 {
            BigButton(label: WordsMix.start) { isMixing = true }
        }
    }

    /// 剛點的那一樣。還沒點之前講可以點。
    private func about(_ shot: TripSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            if let picked {
                Text(WordsTrip.name(picked))
                    .font(Tokens.Fonts.bodyStrong)
                Text(WordsTrip.line(picked))
                    .font(Tokens.Fonts.sub)
                if let from = ThingsPage.origin(picked, shot, answers: answers) {
                    Text(from)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
            } else {
                Text(WordsTrip.thingsHint)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
        }
        .foregroundStyle(Tokens.Colors.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: Tokens.TripPage.cardIcon, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// 怎麼來的。營火一直都在，不寫。
    static func origin(
        _ item: TripItem,
        _ shot: TripSnapshot,
        answers: [Int: TripAnswer]
    ) -> String? {
        switch item {
        case .fire:
            return nil
        case let .find(find):
            let trip = shot.open.values.first { $0.find == find }?.trip
            return shot.found[find].map { WordsTrip.broughtBack(find, trip: trip, time: $0) }
        case let .keep(keep):
            return ThingsPage.time(of: keep, answers: answers).map { WordsTrip.keptOn($0) }
        case let .made(kind):
            return MixRule.all.first { $0.made == kind }.map { WordsTrip.mixedFrom($0) }
        }
    }

    /// 紀念物是回答哪一題得到的，就用那題回答的時刻。
    static func time(of keep: TripKeep, answers: [Int: TripAnswer]) -> Millis? {
        answers.keys.sorted().compactMap { ask -> Millis? in
            guard let answer = answers[ask] else { return nil }
            let perks = TripAsk.perks(ask, pick: answer.pick, answers)
            return perks.contains(.keep(keep)) ? answer.time : nil
        }.first
    }
}
