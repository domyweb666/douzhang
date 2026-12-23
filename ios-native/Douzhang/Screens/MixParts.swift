import SwiftUI

/// 湊東西的一個空格：空的是虛線框，放了東西點一下拿掉。
struct MixSlot: View {
    var item: TripItem?
    var action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Shape.radiusButton)
        Button(action: action) {
            VStack(spacing: Tokens.Layout.tight) {
                if let item {
                    PixelTripIcon(sprite: PixelArt.item(item), size: Tokens.TripPage.icon)
                }
                Text(item.map { WordsTrip.name($0) } ?? WordsMix.slot)
                    .font(Tokens.Fonts.chipSmall)
                    .foregroundStyle(
                        item == nil ? Tokens.Colors.textSecondary : Tokens.Colors.textPrimary
                    )
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(Tokens.Layout.item)
            .frame(maxWidth: .infinity, minHeight: Tokens.TripPage.slotTall)
            .background(item == nil ? Color.clear : Tokens.Colors.soft, in: shape)
            .overlay {
                if item == nil {
                    shape.strokeBorder(
                        Tokens.Colors.textTertiary,
                        style: Tokens.TripPage.slotLine
                    )
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .disabled(item == nil)
        .accessibilityLabel(item.map { WordsMix.picked($0) } ?? WordsMix.slot)
    }
}

/// 湊出來了：圖、名字、那句話、有用處的再一行效果。放不下時捲。
struct MixMade: View {
    var recipe: MixRecipe
    /// false＝效果已經用不到了，不寫
    var useful: Bool
    /// 村民因此想到的新建築
    var craft: CraftKind?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var risen = false

    var body: some View {
        ScrollView {
            HStack(spacing: Tokens.Layout.group) {
                PixelTripIcon(
                    sprite: PixelArt.made(recipe.made),
                    size: Tokens.TripPage.cardIcon
                )
                .scaleEffect(risen ? 1 : Tokens.Motion.celebrateFrom, anchor: .bottom)
                lines
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            withAnimation(reduceMotion ? nil : Tokens.Motion.celebrate) { risen = true }
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(WordsMix.made(recipe.made))
                .font(Tokens.Fonts.bodyStrong)
            Text(WordsMix.line(recipe.made))
                .font(Tokens.Fonts.sub)
            if useful, let effect = recipe.effect {
                Text(WordsMix.effect(effect))
                    .font(Tokens.Fonts.chip)
                    .foregroundStyle(Tokens.Colors.accentText)
            }
            if let craft {
                Text(WordsSpend.idea(craft))
                    .font(Tokens.Fonts.sub)
            }
        }
        .foregroundStyle(Tokens.Colors.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// 沒湊成：左右晃一下。shakes 每加 1 晃一次。
struct MixShake: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size _: CGSize) -> ProjectionTransform {
        let page = Tokens.TripPage.self
        let turn = shakes * page.shakeTimes * 2 * .pi
        return ProjectionTransform(
            CGAffineTransform(translationX: sin(turn) * page.shakeReach, y: 0)
        )
    }
}

/// 東西一格一格排：一格最少 cell 寬，字放大時一排自己變少格。
struct ThingGrid<Content: View>: View {
    @ViewBuilder var content: Content
    @ScaledMetric(relativeTo: .footnote) private var cellWidth = Tokens.TripPage.cell

    var body: some View {
        let column = GridItem(
            .adaptive(minimum: cellWidth),
            spacing: Tokens.Layout.item,
            alignment: .top
        )
        LazyVGrid(columns: [column], spacing: Tokens.Layout.item) { content }
    }
}

/// 一樣東西：圖與名字。變淡的只是提醒，照樣點得到；讀屏把為什麼變淡念出來。
struct ThingCell: View {
    var item: TripItem
    var selected: Bool
    var faded: Bool
    var note: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Tokens.Layout.tight) {
                PixelTripIcon(sprite: PixelArt.item(item), size: Tokens.TripPage.icon)
                Text(WordsTrip.name(item))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(Tokens.TripPage.cellLines)
            }
            .opacity(faded ? Tokens.TripPage.faded : 1)
            .padding(.vertical, Tokens.Layout.item)
            .padding(.horizontal, Tokens.Layout.tight)
            .modifier(TripPickLook(selected: selected))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(WordsTrip.name(item))
        .accessibilityValue(note)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
