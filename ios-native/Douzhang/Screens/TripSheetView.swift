import SwiftUI

/// 出門半頁：去哪裡、帶什麼。按「就這樣」只記下來、收半頁，不開始計時。
/// 不打開這一頁也沒關係，村民會自己挑一條沒走過的路。
struct TripSheetView: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var place: TripPlace
    @State private var tool: TripTool
    @State private var goesDeep = true

    init(start: TripFind) {
        _place = State(initialValue: start.place)
        _tool = State(initialValue: start.tool)
    }

    var body: some View {
        SheetCard(title: WordsTrip.sheetTitle) {
            if let shot = desk.trips {
                VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                    places
                    tools(shot)
                    status(shot)
                    BigButton(label: WordsTrip.confirm) { confirm(shot) }
                }
            }
        }
        .haptic(.selection, trigger: near)
    }

    // MARK: 選

    private var near: TripFind {
        TripFind(place: place, tool: tool, depth: 1)
    }

    private var far: TripFind {
        TripFind(place: place, tool: tool, depth: 2)
    }

    /// 現在選的是哪一樣：近處帶回來了、深處去得了、開關開著，才是深處。
    private func target(_ shot: TripSnapshot) -> TripFind {
        goesDeep && TripPlan.canGo(far, shot) ? far : near
    }

    private func confirm(_ shot: TripSnapshot) {
        trips?.choose(target(shot))
        dismiss()
    }

    // MARK: 畫面

    /// 字放很大時三個地點改成上下排。
    private var places: some View {
        row {
            ForEach(TripPlace.allCases, id: \.self) { option in
                placeButton(option)
            }
        }
    }

    private func tools(_ shot: TripSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(WordsTrip.toolTitle)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            row {
                ForEach(shot.tools, id: \.self) { option in
                    toolButton(option)
                }
            }
        }
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        let wide = HStackLayout(spacing: Tokens.Layout.item)
        let stacked = VStackLayout(spacing: Tokens.Layout.item)
        let arrange = typeSize.isAccessibilitySize ? AnyLayout(stacked) : AnyLayout(wide)
        return arrange { content() }
    }

    private func placeButton(_ option: TripPlace) -> some View {
        let minutes = TripRule.minutes(TripFind(place: option, tool: .bare, depth: 1))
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

    private func toolButton(_ option: TripTool) -> some View {
        let selected = option == tool
        return Button {
            tool = option
        } label: {
            Text(WordsTrip.toolName(option))
                .font(Tokens.Fonts.chip)
                .foregroundStyle(
                    selected ? Tokens.Colors.accentText : Tokens.Colors.textPrimary
                )
                .modifier(TripPickLook(selected: selected))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// 這條路走過沒有；去得了深處多一個開關，只差人數就講還差幾個。
    private func status(_ shot: TripSnapshot) -> some View {
        let short = TripPlan.peopleShort(far, shot)
        return VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            note(statusLine(shot))
            if TripPlan.canGo(far, shot) {
                Toggle(WordsTrip.deep, isOn: $goesDeep)
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .tint(Tokens.Colors.accent)
                    .frame(minHeight: Tokens.Shape.tapMin)
            } else if short > 0 {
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

    /// 走熟的路選了也不會再去：直接講村民會改走哪一條，按下去才不會跟膠囊上的對不起來。
    private func statusLine(_ shot: TripSnapshot) -> String {
        let find = target(shot)
        if shot.found[find] != nil {
            return TripPlan.next(shot, chosen: find).map { WordsTrip.knownSwap($0) }
                ?? WordsTrip.known
        }
        guard shot.walked[find] != nil else { return WordsTrip.fresh }
        return WordsTrip.halfway(TripPlan.left(find, shot))
    }
}

/// 待機時開始鈕下面那顆膠囊：下一趟去哪、帶什麼，點了開出門半頁。部落關掉、還沒算好就不畫。
struct TripCapsule: View {
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?

    var body: some View {
        if let book, book.isOn, let desk, let shot = desk.trips {
            let place = shot.plan?.place ?? trips?.chosen?.place ?? .river
            Button {
                desk.trip.panel = .plan
            } label: {
                HStack(spacing: Tokens.Layout.item) {
                    PixelTripIcon(
                        sprite: PixelArt.place(place),
                        size: Tokens.TripPage.capsuleIcon
                    )
                    Text(TripCapsule.line(shot, place: place))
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

    static func line(_ shot: TripSnapshot, place: TripPlace) -> String {
        guard let plan = shot.plan else { return WordsTrip.stroll(place) }
        let left = shot.walked[plan] == nil ? nil : TripPlan.left(plan, shot)
        return WordsTrip.capsule(plan, left: left)
    }
}
