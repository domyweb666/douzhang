import SwiftUI

/// 五排，一排六格；字放大到 xxLarge 起一排三格。
struct GroveGrid: View {
    var rows: [GroveRowLook]
    var onPick: (GroveItem) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var perRow: Int {
        typeSize >= .xxLarge ? Tokens.GrovePage.perRowBig : Tokens.GrovePage.perRow
    }

    var body: some View {
        ForEach(rows) { row in
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                GroveRowTitle(title: row.title, note: row.note)
                VStack(spacing: Tokens.GrovePage.gap) {
                    ForEach(lines(row.cells), id: \.first?.id) { line in
                        HStack(alignment: .top, spacing: Tokens.GrovePage.gap) {
                            ForEach(line) { look in
                                GroveTile(look: look) { onPick(look.item) }
                                    .equatable()
                                    .id(look.item)
                            }
                        }
                    }
                }
            }
        }
    }

    private func lines(_ cells: [GroveCellLook]) -> [[GroveCellLook]] {
        stride(from: 0, to: cells.count, by: perRow).map { start in
            Array(cells[start ..< min(start + perRow, cells.count)])
        }
    }
}

/// 「第 2 排　站穩」，右邊「蓋好 2 樣」或怎麼開。放不下就換成兩行。
private struct GroveRowTitle: View {
    var title: String
    var note: String?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
                name
                Spacer(minLength: .zero)
                side
            }
            .lineLimit(1)
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                name
                side
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var name: some View {
        Text(title)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.ink)
    }

    @ViewBuilder private var side: some View {
        if let note {
            Text(note)
                .font(Tokens.Fonts.chipSmall)
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
    }
}

/// 一格：小圖、名字、小字，整格可以點。只比 look：點一格只重畫舊的與新的那兩格。
/// 狀態不只靠顏色：小字每一種都寫，還沒開的圖退成灰的，在蓋的圖長到一半。
struct GroveTile: View, Equatable {
    var look: GroveCellLook
    var action: () -> Void

    nonisolated static func == (one: GroveTile, two: GroveTile) -> Bool {
        one.look == two.look
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: .zero) {
                picture
                Text(look.name)
                    .font(Tokens.GrovePage.nameFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                Text(look.under)
                    .font(Tokens.GrovePage.underFont)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            .lineLimit(1)
            .minimumScaleFactor(Tokens.GrovePage.shrink)
            .padding(.vertical, Tokens.GrovePage.tilePadV)
            .frame(maxWidth: .infinity)
            .pixelFrame(fill: fill, edge: edge)
            .overlay(alignment: .topLeading) { tag }
            .overlay { ring }
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(look.spoken)
        .accessibilityAddTraits(look.isPicked ? .isSelected : [])
    }

    @ViewBuilder private var picture: some View {
        if let share = look.share {
            PixelRise(
                god: look.item.god,
                tier: look.item.tier,
                color: look.color,
                share: share,
                size: Tokens.GrovePage.icon
            )
        } else {
            PixelIcon(
                god: look.item.god,
                tier: look.item.tier,
                color: look.color,
                built: true,
                size: Tokens.GrovePage.icon,
                faded: look.state == .shut
            )
        }
    }

    /// 左上的小牌：釘、挑
    @ViewBuilder private var tag: some View {
        if let text = look.tag {
            Text(text)
                .font(Tokens.GrovePage.nameFont)
                .foregroundStyle(Tokens.Pixel.parchHi)
                .padding(.horizontal, Tokens.GrovePage.tagPad)
                .background(Tokens.Pixel.line)
                .offset(x: -Tokens.GrovePage.tagOut, y: -Tokens.GrovePage.tagOut)
        }
    }

    @ViewBuilder private var ring: some View {
        if look.isPicked {
            Rectangle()
                .strokeBorder(Tokens.Pixel.pick, lineWidth: Tokens.Pixel.unit)
                .padding(-Tokens.GrovePage.ringOut)
        }
    }

    private var fill: Color {
        if look.isGold {
            return Tokens.GrovePage.ready
        }
        switch look.state {
        case .built: return Tokens.GrovePage.built
        case .shut: return Tokens.GrovePage.shut
        case .open, .ready, .site: return Tokens.Pixel.parchHi
        }
    }

    private var edge: Color {
        if look.isGold {
            return Tokens.GrovePage.readyEdge
        }
        return look.state == .shut ? Tokens.GrovePage.shutEdge : Tokens.Pixel.line
    }
}
