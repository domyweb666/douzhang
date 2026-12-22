import SwiftUI

/// 出門半頁：只選去哪裡，或讓村民自己挑。按「就這樣」只記下來、收半頁，不開始計時。
/// 會帶什麼回來出發時才抽，這裡只講還有幾樣沒看過。
struct TripSheetView: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 選的地點；nil＝讓他們自己挑
    @State private var place: TripPlace?

    init(start: TripPlace?) {
        _place = State(initialValue: start)
    }

    var body: some View {
        SheetCard(title: WordsTrip.sheetTitle) {
            if let shot = desk.trips {
                VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                    VStack(spacing: Tokens.Layout.item) {
                        places
                        anyButton
                    }
                    status(shot)
                    BigButton(label: WordsTrip.confirm, action: confirm)
                }
            }
        }
        .haptic(.selection, trigger: place)
    }

    private func confirm() {
        trips?.choose(place)
        dismiss()
    }

    // MARK: 選

    /// 字放很大時三個地點改成上下排。
    private var places: some View {
        let wide = HStackLayout(spacing: Tokens.Layout.item)
        let stacked = VStackLayout(spacing: Tokens.Layout.item)
        let arrange = typeSize.isAccessibilitySize ? AnyLayout(stacked) : AnyLayout(wide)
        return arrange {
            ForEach(TripPlace.allCases, id: \.self) { option in
                placeButton(option)
            }
        }
    }

    private func placeButton(_ option: TripPlace) -> some View {
        let minutes = TripRule.minutes(option)
        let selected = option == place
        return Button {
            place = option
        } label: {
            VStack(spacing: Tokens.Layout.tight) {
                PixelTripIcon(sprite: PixelArt.place(option), size: Tokens.TripPage.icon)
                Text(WordsTrip.placeName(option))
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Text(WordsTrip.minutes(minutes))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .padding(.vertical, Tokens.Layout.item)
            .modifier(TripPickLook(selected: selected))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(WordsTrip.placeSpoken(option, minutes: minutes))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var anyButton: some View {
        let selected = place == nil
        return Button {
            place = nil
        } label: {
            Text(WordsTrip.anyPlace)
                .font(Tokens.Fonts.chip)
                .foregroundStyle(
                    selected ? Tokens.Colors.accentText : Tokens.Colors.textPrimary
                )
                .modifier(TripPickLook(selected: selected))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: 狀態

    /// 選的地點現在怎麼樣；人不夠多再加一行還差幾個。
    private func status(_ shot: TripSnapshot) -> some View {
        let short = TripSheetView.peopleShort(shot, place: place)
        return VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            note(TripSheetView.line(shot, place: place))
            if short > 0 {
                note(WordsTrip.peopleShort(short))
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 選了地點就講那裡差幾個人；讓他們自己挑時，哪裡都去不了才講最少差幾個。
    static func peopleShort(_ shot: TripSnapshot, place: TripPlace?) -> Int {
        if let place {
            return shot.peopleShort(place)
        }
        guard shot.roads.open.isEmpty else { return 0 }
        return TripPlace.allCases.map { shot.peopleShort($0) }.filter { $0 > 0 }.min() ?? 0
    }

    /// 選的地點暫時沒有新東西時，直接講他們會去別的地方，按下去才不會跟膠囊上的對不起來。
    static func line(_ shot: TripSnapshot, place: TripPlace?) -> String {
        let next = shot.roads.next(place)
        guard let place else {
            guard let next else {
                let isAll = shot.found.count == TripFind.all.count
                return isAll ? WordsTrip.allKnown : WordsTrip.nearKnown
            }
            return next.left == nil ? WordsTrip.anyNote : WordsTrip.resume(next)
        }
        let unseen = shot.unseen(place)
        let rest = unseen > 0 ? WordsTrip.unseen(unseen) : WordsTrip.known
        if let left = shot.roads.left[place] {
            return "\(WordsTrip.halfway(left))。\(rest)"
        }
        return next == nil || next?.place == place ? rest : "\(rest)，\(WordsTrip.swap)"
    }
}

/// 待機時開始鈕下面那顆膠囊：下一趟去哪，點了開出門半頁。部落關掉、還沒算好就不畫。
struct TripCapsule: View {
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?

    var body: some View {
        if let book, book.isOn, let desk, let shot = desk.trips {
            let stroll = trips?.chosen ?? .river
            Button {
                desk.trip.panel = .plan
            } label: {
                HStack(spacing: Tokens.Layout.item) {
                    PixelTripIcon(
                        sprite: TripCapsule.sprite(shot, stroll: stroll),
                        size: Tokens.TripPage.capsuleIcon
                    )
                    Text(TripCapsule.line(shot, stroll: stroll))
                        .font(Tokens.Fonts.chip)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, Tokens.Layout.cardPad)
                .padding(.vertical, Tokens.Layout.tight)
                .frame(minHeight: Tokens.Shape.tapMin)
                .background(Tokens.Colors.card, in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .accessibilityHint(WordsTrip.capsuleHint)
        }
    }

    /// 地點的小圖；讓村民自己挑時還不知道去哪，畫一個村民。
    private static func sprite(_ shot: TripSnapshot, stroll: TripPlace) -> PixelSprite {
        guard let next = shot.next else { return PixelArt.place(stroll) }
        return next.place.map { PixelArt.place($0) } ?? PixelArtSpirits.villager
    }

    /// stroll 是哪裡都沒有新東西時去走走的地方。
    static func line(_ shot: TripSnapshot, stroll: TripPlace) -> String {
        shot.next.map { WordsTrip.capsule($0) } ?? WordsTrip.stroll(stroll)
    }
}
