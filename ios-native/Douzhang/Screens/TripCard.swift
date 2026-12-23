import SwiftUI

/// 休息畫面中間那一張，一次最多一張：先是見聞卡，收掉後有題目換提問卡，沒有題目換湊東西，
/// 都沒有就剩兩顆膠囊「東西」「部落」。有題目的那次，湊東西改從「東西」進。
/// 走到哪只記在這裡：下一顆是新的休息，自己從頭來。部落在設定裡關掉就整塊不畫。
struct TripRestCard: View {
    private enum Stage: Equatable {
        case card, mix, done
        case ask(Int)
    }

    var run: RestRun
    var onTribe: () -> Void
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = Stage.card

    var body: some View {
        ZStack {
            if let book, book.isOn, let desk, let shot = desk.trips {
                card(shot, desk: desk)
            }
        }
        .frame(maxWidth: .infinity)
        // 字再放大，時間就沒有位子了
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .task { await openForShot() }
    }

    @ViewBuilder
    private func card(_ shot: TripSnapshot, desk: TribeDesk) -> some View {
        switch stage {
        case .card:
            if let last = shot.last {
                LandCard(
                    last: last,
                    shot: shot,
                    gain: desk.snapshot?.lastGain,
                    restStart: run.restStart,
                    closeLabel: closeLabel(shot),
                    onClose: { move(to: after(shot)) }
                )
                .id(last.key)
                .transition(.opacity)
            } else {
                pills(desk)
            }
        case let .ask(ask):
            TripAskCard(ask: ask) { move(to: .done) }
                .transition(.opacity)
        case .mix:
            MixCard(shot: shot) { move(to: .done) }
                .transition(.opacity)
        case .done:
            pills(desk).transition(.opacity)
        }
    }

    private func pills(_ desk: TribeDesk) -> some View {
        TripPillRow {
            TripPill(label: WordsTrip.thingsShort) { desk.trip.panel = .things }
            TripPill(label: WordsTribeUI.goTribe, action: onTribe)
        }
    }

    /// 見聞卡之後是什麼。還能湊幾次只問小本子：地圖走完之後的那幾顆也能湊。
    private func after(_ shot: TripSnapshot) -> Stage {
        if let ask = shot.ask {
            return .ask(ask)
        }
        return (trips?.triesLeft(shot) ?? 0) > 0 ? .mix : .done
    }

    private func closeLabel(_ shot: TripSnapshot) -> String {
        switch after(shot) {
        case .ask: WordsTrip.someone
        case .mix: WordsTrip.toMix
        case .card, .done: WordsTrip.fine
        }
    }

    private func move(to next: Stage) {
        withAnimation(reduceMotion ? nil : Tokens.Motion.transition) { stage = next }
    }

    /// 開發版截圖走查：見聞卡收掉，停在提問卡或湊東西；reply 再替他選第二個，看得到什麼。
    private func openForShot() async {
        guard let shot = LaunchOptions.tripShot, shot.isRest else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        guard let now = desk?.trips else { return }
        stage = after(now)
        if shot == .restReply, case let .ask(ask) = stage {
            trips?.answer(ask, pick: 1, now: TimeText.nowMillis())
        }
    }
}

/// 見聞卡上寫什麼、畫哪張圖。
struct TripFace {
    var title: String?
    var line: String?
    var extra: String?
    /// nil 就畫這顆換到的物資
    var sprite: PixelSprite?

    /// stop 是這趟現在看到的那一格；紮營、走的都是走過的、沒有出門的都沒有。
    init(_ last: TripLast, stop: LandStop?, gain: TribeGain?) {
        if let stop {
            title = WordsTrip.cardTitle(stop)
            line = WordsLand.line(stop)
            extra = WordsLand.extra(stop)
            sprite = TripFace.sprite(stop)
            return
        }
        switch last.end {
        case let .camped(minutes)?:
            title = WordsTrip.campTitle
            line = WordsTrip.camp(minutes)
            sprite = PixelArt.camp(level: 0)
        case .walked?:
            title = WordsTrip.backTitle
            line = WordsTrip.backLine
            sprite = PixelArtSpirits.villager
        case .hauled?:
            title = WordsTrip.hauledTitle
            line = WordsTrip.hauledLine
            sprite = PixelArtSpirits.villager
        case nil:
            title = gain.map { WordsTribeUI.gain($0) }
        }
    }

    private static func sprite(_ stop: LandStop) -> PixelSprite {
        if let guest = stop.guest {
            return PixelArt.goody(guest.who)
        }
        if let find = stop.find {
            return PixelArt.find(find)
        }
        return stop.isBase ? PixelArt.camp(level: 0) : PixelArt.bio(stop.bio)
    }
}
