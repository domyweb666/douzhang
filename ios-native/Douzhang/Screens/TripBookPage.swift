import SwiftUI

/// 見聞錄：日記最上面那一列推進來的一頁。三個地點各八格，再一區紀念物。
/// 沒看過的是剪影加「？」，有線索的寫出要帶什麼。離開這一頁就全部算看過。
struct TripBookPage: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @State private var opened: TripItem?
    @ScaledMetric(relativeTo: .footnote) private var cellWidth = Tokens.TripPage.cell

    var body: some View {
        ScrollView {
            if let shot = desk.trips {
                VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                    ForEach(TripPlace.allCases, id: \.self) { place in
                        section(place, shot: shot)
                    }
                    keeps(shot.keeps)
                }
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.top, Tokens.Space.s)
                .padding(.bottom, Tokens.Space.section)
                .background(PromptTouches())
            }
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle(WordsTrip.bookTitle(desk.trips?.found.count ?? 0))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $opened) { item in
            TripItemSheet(item: item).environment(desk)
        }
        .onDisappear(perform: markAll)
    }

    private func markAll() {
        for find in TripFind.all where desk.trips?.found[find] != nil {
            trips?.markSeen(find)
        }
    }

    private func section(_ place: TripPlace, shot: TripSnapshot) -> some View {
        block(WordsTrip.placeName(place)) {
            grid {
                ForEach(TripFind.all.filter { $0.place == place }, id: \.id) { find in
                    if shot.found[find] != nil {
                        known(.find(find), isNew: trips?.seen.contains(find) == false)
                    } else {
                        unknown(find, hinted: shot.hints.contains(place))
                    }
                }
            }
        }
    }

    private func keeps(_ keeps: [TripKeep]) -> some View {
        block(WordsTrip.keepsTitle) {
            if keeps.isEmpty {
                Text(WordsTrip.keepsEmpty)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                grid {
                    ForEach(keeps, id: \.self) { keep in
                        known(.keep(keep), isNew: false)
                    }
                }
            }
        }
    }

    private func block(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(title)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            content()
                .modifier(TribeCardLook())
        }
    }

    /// 一格最少 cellWidth 寬，字放大時一排自己變少格。
    private func grid(@ViewBuilder _ content: () -> some View) -> some View {
        let column = GridItem(
            .adaptive(minimum: cellWidth),
            spacing: Tokens.Layout.item,
            alignment: .top
        )
        return LazyVGrid(columns: [column], spacing: Tokens.Layout.group) { content() }
    }

    // MARK: 一格

    private func known(_ item: TripItem, isNew: Bool) -> some View {
        Button {
            opened = item
        } label: {
            VStack(spacing: Tokens.Layout.tight) {
                PixelTripIcon(sprite: PixelArt.item(item), size: Tokens.TripPage.icon)
                caption(WordsTrip.name(item), color: Tokens.Colors.textPrimary)
                if isNew {
                    TribeNewTag()
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(WordsTrip.name(item))
        .accessibilityValue(isNew ? WordsTribeUI.fresh : "")
    }

    private func unknown(_ find: TripFind, hinted: Bool) -> some View {
        VStack(spacing: Tokens.Layout.tight) {
            PixelTripIcon(
                sprite: PixelArt.find(find),
                known: false,
                size: Tokens.TripPage.icon
            )
            caption(
                hinted ? WordsTrip.hint(find) : WordsTrip.unknown,
                color: Tokens.Colors.textSecondary
            )
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hinted ? WordsTrip.hintSpoken(find) : WordsTrip.unknownSpoken)
    }

    private func caption(_ text: String, color: Color) -> some View {
        Text(text)
            .font(Tokens.Fonts.caption)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .lineLimit(Tokens.TripPage.cellLines)
    }
}

/// 日記最上面那一列：「見聞錄 7／24」，點了推進見聞錄。有還沒看過的就標「新的」。
struct TripBookRow: View {
    var shot: TripSnapshot
    var action: () -> Void
    @Environment(TripBook.self) private var trips: TripBook?

    private var isNew: Bool {
        guard let trips else { return false }
        return shot.found.keys.contains { !trips.seen.contains($0) }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.item) {
                Text(WordsTrip.book)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isNew {
                    TribeNewTag()
                }
                Text(WordsTrip.count(shot.found.count))
                    .font(Tokens.Fonts.body)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textSecondary)
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Colors.textTertiary)
            }
            .modifier(TribeCardLook())
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(WordsTrip.bookTitle(shot.found.count))
        .accessibilityValue(isNew ? WordsTribeUI.fresh : "")
    }
}

/// 日記裡「村民記下的」：回答某幾題多出來的一段，新的在上。
struct TripTales: View {
    var tales: [TripTale]

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(WordsTrip.talesTitle)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(tales.reversed(), id: \.ask) { tale in
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribeUI.historyDay(tale.time))
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                    Text(WordsTrip.tale(tale.ask))
                        .font(Tokens.Fonts.body)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .modifier(TribeCardLook())
                .accessibilityElement(children: .combine)
            }
        }
    }
}
