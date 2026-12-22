import Accessibility
import SwiftUI

/// 休息畫面的提問卡。題目與兩個選項放不下時整塊捲。
struct TripAskCard: View {
    var ask: Int
    var onPick: () -> Void
    /// 收掉這張；true＝剛把得到的東西擺進部落
    var onDone: (Bool) -> Void

    var body: some View {
        ScrollView {
            TripAskBody(ask: ask, onPick: onPick, onDone: onDone)
                .background(PromptTouches())
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(TribeCardLook())
        // 字再放大，時間就沒有位子了
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// 待機與整頁部落：點頭上有泡泡的村民開的半頁。內容跟提問卡同一份。
struct TripAskSheet: View {
    var ask: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetCard(title: WordsTrip.askTitle) {
            TripAskBody(ask: ask, onPick: {}, onDone: { _ in dismiss() })
        }
    }
}

/// 村民說的話，下面兩個選項，直接寫會得到什麼；選了就換成得到的東西。
/// 選了沒有看小本子（TripBook.sheet.answers），不自己記一份：選了不能改。
struct TripAskBody: View {
    var ask: Int
    var onPick: () -> Void
    var onDone: (Bool) -> Void
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?

    private var answers: [Int: TripAnswer] {
        trips?.sheet.answers ?? [:]
    }

    var body: some View {
        let pick = answers[ask]?.pick
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            if let pick {
                result(pick)
            } else {
                question
                option(0)
                option(1)
            }
        }
        .haptic(.selection, trigger: pick)
    }

    /// 第幾個選項得到什麼。
    private func perks(_ pick: Int) -> [TripPerk] {
        guard let options = TripAsk.question(ask)?.options,
              options.indices.contains(pick) else { return [] }
        return options[pick].map { $0.settled(answers) }
    }

    // MARK: 還沒選

    private var question: some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelTripIcon(sprite: PixelArtSpirits.villager, size: Tokens.TripPage.icon)
            Text(WordsTrip.ask(ask))
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func option(_ pick: Int) -> some View {
        Button {
            choose(pick)
        } label: {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTrip.option(ask, pick: pick))
                    .font(Tokens.Fonts.chip)
                    .foregroundStyle(Tokens.Colors.accentText)
                Text(WordsTrip.gains(perks(pick)))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tokens.Layout.cardPad)
            .padding(.vertical, Tokens.Layout.item)
            .modifier(TripPickLook(selected: false))
        }
        .buttonStyle(PressStyle())
    }

    private func choose(_ pick: Int) {
        guard let trips else { return }
        let got = WordsTrip.gains(perks(pick))
        onPick()
        trips.answer(ask, pick: pick, now: TimeText.nowMillis())
        AccessibilityNotification.Announcement(got).post()
    }

    // MARK: 選好了

    private func result(_ pick: Int) -> some View {
        let got = perks(pick)
        return VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            ForEach(got.indices, id: \.self) { index in
                gained(got[index])
            }
            TripPillRow {
                if let item = puttable(got) {
                    TripPill(label: WordsTrip.put, strong: true) { put(item) }
                }
                TripPill(label: WordsTrip.fine) { onDone(false) }
            }
        }
    }

    private func gained(_ perk: TripPerk) -> some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelTripIcon(sprite: perk.sprite, size: Tokens.TripPage.icon)
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTrip.gain(perk))
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                if let line = TripAskBody.line(perk) {
                    Text(line)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    /// 紀念物的那句話、日記多出來的那一段。
    private static func line(_ perk: TripPerk) -> String? {
        switch perk {
        case let .keep(keep): WordsTrip.line(.keep(keep))
        case let .tale(ask): WordsTrip.tale(ask)
        case .tool, .spareTool, .folk, .hint: nil
        }
    }

    /// 得到的紀念物還可以擺：沒擺著、也沒擺滿。
    private func puttable(_ perks: [TripPerk]) -> TripItem? {
        guard !desk.trip.isFull else { return nil }
        for case let .keep(keep) in perks where !desk.trip.isShown(.keep(keep)) {
            return .keep(keep)
        }
        return nil
    }

    private func put(_ item: TripItem) {
        if let trips {
            desk.trip.put(item, book: trips, now: TimeText.nowMillis())
        }
        onDone(true)
    }
}
