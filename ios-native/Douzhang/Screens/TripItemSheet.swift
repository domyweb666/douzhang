import SwiftUI

/// 點擺出來的東西、點見聞錄的一格開的半頁：名字、那句話、哪一天帶回來的，下面一顆擺出來或收起來。
struct TripItemSheet: View {
    var item: TripItem
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetCard(title: WordsTrip.name(item)) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                PixelTripIcon(sprite: PixelArt.item(item), size: Tokens.TripPage.largeIcon)
                    .frame(maxWidth: .infinity)
                Text(WordsTrip.line(item))
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let day {
                    Text(day)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                button
            }
        }
        .onAppear {
            if case let .find(find) = item {
                trips?.markSeen(find)
            }
        }
    }

    private var button: some View {
        let isOut = desk.trip.isShown(item)
        let isBlocked = !isOut && desk.trip.isFull
        let label = isOut ? WordsTrip.hide : WordsTrip.show
        return BigButton(
            label: isBlocked ? WordsTrip.shelfFull : label,
            second: true,
            disabled: isBlocked
        ) {
            toggle(isOut: isOut)
        }
    }

    private var day: String? {
        switch item {
        case let .find(find):
            desk.trips?.found[find].map { WordsTrip.broughtBack($0) }
        case let .keep(keep):
            TripItemSheet.time(of: keep, answers: trips?.sheet.answers ?? [:])
                .map { WordsTrip.keptOn($0) }
        }
    }

    /// 紀念物是回答哪一題得到的，就用那題回答的時刻。
    static func time(of keep: TripKeep, answers: [Int: TripAnswer]) -> Millis? {
        for question in TripAsk.all {
            guard let answer = answers[question.id],
                  question.options.indices.contains(answer.pick) else { continue }
            if question.options[answer.pick].contains(.keep(keep)) {
                return answer.at
            }
        }
        return nil
    }

    private func toggle(isOut: Bool) {
        if let trips {
            let now = TimeText.nowMillis()
            if isOut {
                trips.hide(item, now: now)
            } else {
                desk.trip.put(item, book: trips, now: now)
            }
        }
        dismiss()
    }
}
