import SwiftUI

extension TripPerk {
    /// 選了之後那一行前面的小圖。
    var sprite: PixelSprite {
        switch self {
        case let .keep(keep): PixelArt.keep(keep)
        case let .hint(place): PixelArt.place(place)
        case .folk, .tale: PixelArtSpirits.villager
        }
    }
}

/// 休息畫面卡片裡的小鈕。那一頁的主色鈕是「回來了」，所以 strong 只用淡的主色底。
struct TripPill: View {
    var label: String
    var strong = false
    var disabled = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Fonts.chip)
                .foregroundStyle(color)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapMin)
                .padding(.horizontal, Tokens.Layout.group)
                .background(
                    strong ? Tokens.Colors.soft : Tokens.Colors.fillButton,
                    in: Capsule()
                )
        }
        .buttonStyle(PressStyle())
        .disabled(disabled)
    }

    private var color: Color {
        if disabled {
            return Tokens.Colors.disabledText
        }
        return strong ? Tokens.Colors.accentText : Tokens.Colors.textPrimary
    }
}

/// 兩顆小鈕並排；字放大到放不下就上下排。
struct TripPillRow<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Tokens.Layout.item) { content }
            VStack(spacing: Tokens.Layout.item) { content }
        }
    }
}

/// 可以選的一塊（東西、提問的選項）：選中的是淡主色底加外框。
struct TripPickLook: ViewModifier {
    var selected: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Shape.radiusButton)
        content
            .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapMin)
            .background(selected ? Tokens.Colors.soft : Tokens.Colors.fillButton, in: shape)
            .overlay {
                if selected {
                    shape.strokeBorder(
                        Tokens.Colors.accentText,
                        lineWidth: Tokens.TripPage.pickLine
                    )
                }
            }
            .contentShape(shape)
    }
}

/// 出門的半頁都從這裡開：看不見、點不到，自己沒有別的 sheet。
/// 首頁一個、整頁部落一個；整頁開著時首頁那個 presents 是 false，不會兩邊各開各的。
struct TripPanelHost: View {
    var desk: TribeDesk
    var presents = true

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .sheet(item: panel) { which in
                sheetBody(which).environment(desk)
            }
    }

    private var panel: Binding<TripPanel?> {
        Binding(
            get: { presents ? desk.trip.panel : nil },
            set: { next in
                if next == nil, presents {
                    desk.trip.panel = nil
                }
            }
        )
    }

    @ViewBuilder
    private func sheetBody(_ which: TripPanel) -> some View {
        switch which {
        case let .ask(ask): TripAskSheet(ask: ask)
        case .things: ThingsPage()
        case let .spend(spot): SpendSheet(first: spot)
        }
    }
}
