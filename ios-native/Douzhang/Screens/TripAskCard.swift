import Accessibility
import SwiftUI

/// 休息畫面的提問卡。題目與兩個選項放不下時整塊捲。
struct TripAskCard: View {
    var ask: Int
    var onDone: () -> Void

    var body: some View {
        ScrollView {
            TripAskBody(ask: ask, onDone: onDone)
                .background(PromptTouches())
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(TribeCardLook())
    }
}

/// 整頁部落：點頭上有泡泡的村民開的半頁。內容跟提問卡同一份。
struct TripAskSheet: View {
    var ask: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetCard(title: WordsTrip.askTitle) {
            TripAskBody(ask: ask, onDone: { dismiss() })
        }
    }
}

/// 村民說的話，下面兩個選項，直接寫會得到什麼；選了就換成得到的東西。
/// 選了沒有看小本子（TripBook.sheet.answers），不自己記一份：選了不能改。
struct TripAskBody: View {
    var ask: Int
    var onDone: () -> Void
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
        TripAsk.perks(ask, pick: pick, answers)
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
            TripPill(label: WordsTrip.fine, strong: true, action: onDone)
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
        case .folk, .hint: nil
        }
    }
}
