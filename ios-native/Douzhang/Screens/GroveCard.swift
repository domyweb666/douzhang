import SwiftUI

/// 說明卡要寫什麼：名字、還差多少、蓋好之後多什麼、那顆鈕。
struct GroveCardLook: Equatable {
    var item: GroveItem
    var title: String
    var needs: [GroveNeedLook]
    var effect: String
    /// 蓋好的沒有鈕
    var ask: GroveAsk?

    static func make(_ cell: GroveCell, in shot: TribeSnapshot) -> GroveCardLook {
        GroveCardLook(
            item: cell.item,
            title: WordsTribe.thingName(cell.item.god, tier: cell.item.tier),
            needs: GroveNeedLook.list(need: cell.need, lack: cell.lack),
            effect: WordsGrove.effect(cell.item, isBuilt: cell.state == .built),
            ask: GroveAsk.make(cell, next: shot.grove.next, canGive: canGive(cell))
        )
    }

    /// 這個工地現在送得出幾份：還要付的減掉還差的。
    private static func canGive(_ cell: GroveCell) -> Int {
        cell.need.reduce(0) { sum, part in
            sum + max(0, part.value - (cell.lack[part.key] ?? 0))
        }
    }
}

/// 點了一格，最下面出現的說明卡。直接出現，不滑上來：手指一放開就看得到。
/// 換一格時讀屏的焦點移到名字，接著往下就是還差多少與那顆鈕。
struct GroveCard: View {
    var look: GroveCardLook
    var onClose: () -> Void
    var onAsk: (GroveAsk) -> Void
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            HStack(spacing: Tokens.Layout.item) {
                Text(look.title)
                    .font(Tokens.GrovePage.nameBig)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                Spacer(minLength: .zero)
                GroveWordButton(label: WordsGrove.close, action: onClose)
            }
            if !look.needs.isEmpty {
                GroveNeeds(needs: look.needs)
                    .accessibilityElement(children: .combine)
            }
            Text(look.effect)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let ask = look.ask {
                PixelButton(label: WordsGrove.ask(ask), size: .mid, disabled: !ask.isActive) {
                    onAsk(ask)
                }
                .padding(.top, Tokens.Layout.tight)
            }
        }
        .padding(.horizontal, Tokens.Layout.cardPad)
        .padding(.top, Tokens.Layout.item)
        .padding(.bottom, Tokens.Layout.group)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { isTitleFocused = true }
        .onChange(of: look.item) { _, _ in isTitleFocused = true }
    }
}

/// 說明卡的底：上緣一條線，亮階的紙鋪到螢幕最下面。
struct GroveCardFloor: View {
    var body: some View {
        PixelSlab(fill: Tokens.Pixel.parchHi, glint: Tokens.Pixel.parchHi)
            .ignoresSafeArea(edges: .bottom)
    }
}

/// 說明卡多高：照內容，最高 most；再多就在卡裡捲，鈕一定按得到。
/// 直接問內容要多高，不先畫一次再量：第一次點開不會跳一下。
struct GroveCardFit<Content: View>: View {
    var most: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        GroveCardLayout(most: most) {
            ViewThatFits(in: .vertical) {
                content
                ScrollView {
                    content.background(PromptTouches())
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .padding(.top, Tokens.Pixel.unit)
        // 先給卡它要的高度，剩下的才是捲動區
        .layoutPriority(1)
    }
}

private struct GroveCardLayout: Layout {
    var most: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard let card = subviews.first else { return .zero }
        let free = ProposedViewSize(width: proposal.width, height: nil)
        let size = card.sizeThatFits(free)
        return CGSize(width: proposal.width ?? size.width, height: min(size.height, most))
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
