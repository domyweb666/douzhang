import SwiftUI

extension TripPerk {
    /// 「剩下那樣工具」換成真的那一樣：看第 1 題選了哪個（跟 TripAsk.gains 同一條規則）。
    func settled(_ answers: [Int: TripAnswer]) -> TripPerk {
        guard self == .spareTool else { return self }
        let first = TripAsk.gains(answers.filter { $0.key == TripAsk.all.first?.id })
        return .tool(first.tools.contains(.blade) ? .jar : .blade)
    }

    /// 選了之後那一行前面的小圖。
    var sprite: PixelSprite {
        switch self {
        case let .keep(keep): PixelArt.keep(keep)
        case let .hint(place): PixelArt.place(place)
        case .tool, .spareTool, .folk, .tale: PixelArtSpirits.villager
        }
    }
}

/// 休息畫面卡片裡的小鈕。那一頁的主色鈕是「回來了」，所以 strong 只用淡的主色底。
struct TripPill: View {
    var label: String
    var strong = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Fonts.chip)
                .foregroundStyle(strong ? Tokens.Colors.accentText : Tokens.Colors.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapMin)
                .padding(.horizontal, Tokens.Layout.group)
                .background(
                    strong ? Tokens.Colors.soft : Tokens.Colors.fillButton,
                    in: Capsule()
                )
        }
        .buttonStyle(PressStyle())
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

/// 可以選的一塊（地點、工具）：選中的是淡主色底加外框。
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

/// 出門探險的半頁都從這裡開：看不見、點不到，自己沒有別的 sheet。
/// 首頁一個、整頁部落一個；整頁開著時首頁那個 presents 是 false，不會兩邊各開各的。
struct TripPanelHost: View {
    var desk: TribeDesk
    var presents = true
    @Environment(TripBook.self) private var trips: TripBook?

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
        case .plan: TripSheetView(start: start)
        case let .ask(ask): TripAskSheet(ask: ask)
        case let .item(item): TripItemSheet(item: item)
        }
    }

    /// 一打開停在下一趟要去的那條；沒有新的路就停在上次選的。
    private var start: TripFind {
        desk.trips?.plan ?? trips?.chosen ?? TripFind(place: .river, tool: .bare, depth: 1)
    }
}
