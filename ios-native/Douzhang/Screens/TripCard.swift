import SwiftUI

/// 休息畫面中間那一張，一次最多一張：先是見聞卡，收掉後有題目才換成提問卡，都沒有就剩一顆「去部落」。
/// 收掉了沒只記在這裡：下一顆是新的休息，自己從頭來。部落在設定裡關掉就整塊不畫。
struct TripRestCard: View {
    var run: RestRun
    var onTribe: () -> Void
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 收掉的是哪一顆的見聞卡
    @State private var closed: String?
    /// 剛把東西擺進部落
    @State private var placed = false
    /// 收掉見聞卡那一刻等著問的題號
    @State private var asking: Int?
    /// 在這張卡上選了：題目已經不算等著問，卡片還要留著講得到什麼
    @State private var replied = false

    var body: some View {
        ZStack {
            if let book, book.isOn, let desk, let shot = desk.snapshot {
                stage(desk, gain: shot.lastGain)
            }
        }
        .frame(maxWidth: .infinity)
        .task { await openForShot() }
    }

    @ViewBuilder
    private func stage(_ desk: TribeDesk, gain: TribeGain?) -> some View {
        if let last = desk.trips?.last, last.key != closed {
            TripCard(
                last: last,
                gain: gain,
                restStart: run.restStart,
                onClose: { close(last, put: $0) },
                onTribe: onTribe
            )
            .id(last.key)
            .transition(.opacity)
        } else if let asking, replied || desk.trips?.ask == asking {
            TripAskCard(ask: asking, onPick: { replied = true }, onDone: finish)
                .transition(.opacity)
        } else {
            SoftPill(
                label: placed ? WordsTrip.putDone : WordsTribeUI.goTribe,
                a11yLabel: placed ? WordsTrip.putDone : WordsTribeUI.goTribe,
                action: onTribe
            )
            .transition(.opacity)
        }
    }

    private func close(_ last: TripLast, put: Bool) {
        withAnimation(reduceMotion ? nil : Tokens.Motion.transition) {
            closed = last.key
            placed = put
            asking = desk?.trips?.ask
        }
    }

    private func finish(put: Bool) {
        withAnimation(reduceMotion ? nil : Tokens.Motion.transition) {
            asking = nil
            replied = false
            placed = placed || put
        }
    }

    /// 開發版截圖走查：見聞卡收掉、停在提問卡；reply 再替他選第二個，看得到什麼。
    private func openForShot() async {
        let shot = LaunchOptions.tripShot
        guard shot == .restAsk || shot == .restReply else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        guard let last = desk?.trips?.last else { return }
        close(last, put: false)
        if shot == .restReply, let asking {
            replied = true
            trips?.answer(asking, pick: 1, now: TimeText.nowMillis())
        }
    }
}

/// 見聞卡：村民帶回什麼（圖、名字、那句話），下面小字是這顆換到的物資。
/// 紮營、走熟了、沒有出門的那顆都用同一張。字放大放不下時只有上半捲，兩顆鈕一直看得到。
struct TripCard: View {
    var last: TripLast
    /// 最後那顆的標籤被刪掉時是 nil：不講物資
    var gain: TribeGain?
    var restStart: Millis
    /// 收掉這張；true＝剛把東西擺進部落
    var onClose: (Bool) -> Void
    var onTribe: () -> Void
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var risen = false
    /// 帶回新東西的那一下輕震
    @State private var cheers = 0

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            ScrollView {
                HStack(spacing: Tokens.Layout.group) {
                    picture
                    lines
                }
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
            buttons
        }
        .modifier(TribeCardLook())
        // 字再放大，時間就沒有位子了
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .haptic(.impact(weight: .light), trigger: cheers)
        .task { await rise() }
    }

    /// 剛帶回來的那一樣。
    private var found: TripFind? {
        guard case let .found(find)? = last.end else { return nil }
        return find
    }

    // MARK: 圖與字

    private var picture: some View {
        art
            .scaleEffect(risen ? 1 : Tokens.Motion.celebrateFrom, anchor: .bottom)
            .opacity(risen ? 1 : 0)
    }

    @ViewBuilder private var art: some View {
        let size = Tokens.TripPage.cardIcon
        switch last.end {
        case let .found(find)?:
            PixelTripIcon(sprite: PixelArt.find(find), size: size)
        case .camped?:
            PixelTripIcon(sprite: PixelArt.camp(), size: size)
        case let .familiar(place, _)?:
            PixelTripIcon(sprite: PixelArt.place(place), size: size)
        case nil:
            goodsArt(size: size)
        }
    }

    /// 沒有出門的那顆：第一顆是營火，其他是那種物資蓋得出來的小東西。
    @ViewBuilder
    private func goodsArt(size: CGFloat) -> some View {
        if let gain, !gain.isFirst {
            PixelIcon(
                god: TribeRule.god(gain.typeId),
                tier: 0,
                color: gain.color,
                built: true,
                size: size
            )
        } else {
            PixelFire(size: size)
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            if let title {
                Text(title)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
            ForEach(details, id: \.self) { line in
                Text(line)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
            ForEach(smalls, id: \.self) { line in
                Text(line)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var title: String? {
        switch last.end {
        case let .found(find)?: WordsTrip.name(find)
        case let .camped(find, _, _)?: WordsTrip.campTitle(find.place)
        case let .familiar(place, _)?: WordsTrip.backTitle(place)
        case nil: gain.map { WordsTribeUI.gain($0) }
        }
    }

    private var details: [String] {
        switch last.end {
        case let .found(find)?: [WordsTrip.line(find)]
        case let .camped(find, _, times)?: [WordsTrip.camp(find.place, times: times)]
        case let .familiar(place, times)?: [WordsTrip.familiar(place, times: times)]
        case nil: []
        }
    }

    /// 還要走多久、換到的物資、到了新時代。
    private var smalls: [String] {
        var list: [String] = []
        if case let .camped(_, left, _)? = last.end {
            list.append(WordsTrip.left(left))
        }
        if let gain, last.end != nil {
            list.append(WordsTrip.goods(gain))
        }
        if let era = gain?.era {
            list.append(WordsTribeUI.eraOpened(era))
        }
        return list
    }

    // MARK: 兩顆鈕

    private var buttons: some View {
        TripPillRow {
            TripPill(label: closeLabel, strong: true, action: close)
            TripPill(label: WordsTribeUI.goTribe, action: onTribe)
        }
    }

    /// 帶回來的這一樣還可以擺：不是新發現、已經擺著、擺滿了都不行。
    private var canPut: Bool {
        guard let found, trips != nil else { return false }
        return !desk.trip.isShown(.find(found)) && !desk.trip.isFull
    }

    private var closeLabel: String {
        if canPut {
            return WordsTrip.put
        }
        guard let found, !desk.trip.isShown(.find(found)) else { return WordsTrip.fine }
        return WordsTrip.collect
    }

    private func close() {
        let puts = canPut
        if let found, let trips {
            trips.markSeen(found)
            if puts {
                desk.trip.put(.find(found), book: trips, now: TimeText.nowMillis())
            }
        }
        onClose(puts)
    }

    /// 等換頁停穩再彈，才看得到。從別頁回來、重開 app 不重演也不震；減少動態時不彈，照樣震。
    private func rise() async {
        let age = TimeText.nowMillis() - restStart
        guard age < Tokens.TribePage.gainWindowMs else {
            risen = true
            return
        }
        if reduceMotion {
            risen = true
        }
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
        guard !Task.isCancelled else { return }
        if found != nil {
            cheers += 1
        }
        withAnimation(reduceMotion ? nil : Tokens.Motion.celebrate) {
            risen = true
        }
    }
}
