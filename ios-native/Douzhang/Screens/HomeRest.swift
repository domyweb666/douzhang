import SwiftUI

/// 休息：左上標籤、中間倒數的環、這趟換到什麼的那張卡（TribeGainCard，點了開整頁部落）、「回來了」。
/// 右上的「科技樹」由 HomeTribe 疊上去。上下怎麼分在 HomeRestStack。
struct HomeRest: View {
    var run: RestRun
    /// 開整頁部落
    var onTribe: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        HomeRestStack {
            TagChip(
                type: Machine.typeOf(model.state, run.typeId),
                tint: model.state.tint(typeId: run.typeId)
            )
            // 跟右上的「科技樹」、下面的卡片同一個上限：再大會疊到「科技樹」
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            RestRing(run: run)
            TribeGainCard(run: run, onOpen: onTribe)
            BigButton(label: Words.backFromRestButton) { model.backFromRest() }
        }
        .padding(.top, Tokens.Space.m)
        .padding(.bottom, Tokens.Layout.bottomClear + Tokens.Space.m)
    }
}

/// 休息那頁上下怎麼分，子畫面照順序是標籤、環、卡片、按鈕。標籤與按鈕多高就多高；
/// 卡片照自己的內容，但最多到「時間還放得下」為止（多的在卡片裡捲）；剩下的都給環。
struct HomeRestStack: Layout {
    /// 卡片給多高。wanted 是內容要的高，room 是扣掉標籤與按鈕剩下的高。
    static func cardHeight(wanted: CGFloat, room: CGFloat, clock: CGFloat) -> CGFloat {
        min(wanted, max(0, room - clock))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let tall = subviews.reduce(Tokens.TripPage.clockRoom) { sum, view in
            sum + view.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)).height
        }
        return CGSize(width: proposal.width ?? .zero, height: proposal.height ?? tall)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        guard subviews.count == 4 else { return }
        let free = ProposedViewSize(width: bounds.width, height: nil)
        let chip = subviews[0].sizeThatFits(free).height
        let button = subviews[3].sizeThatFits(free).height
        let gap = Tokens.Layout.group
        let room = bounds.height - chip - button - gap
        let card = Self.cardHeight(
            wanted: subviews[2].sizeThatFits(free).height,
            room: room,
            clock: Tokens.TripPage.clockRoom
        )
        let heights = [chip, max(0, room - card), card, button]
        var top = bounds.minY
        for (index, height) in heights.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX, y: top),
                proposal: ProposedViewSize(width: bounds.width, height: height)
            )
            // 卡片跟按鈕中間空一格
            top += height + (index == 2 ? gap : 0)
        }
    }
}
