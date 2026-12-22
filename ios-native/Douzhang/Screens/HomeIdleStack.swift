import SwiftUI

/// 待機那頁上下怎麼分（12-13 首頁 A 版）：最下面先留一塊，佔整頁的 Home.pileShare；
/// 開始鈕那排疊在它上面；剩下的上面那塊給「在做什麼」與大時間，在裡面置中。
/// 小手機或字放大時，上面的字放不下就先縮下面那塊，最少留 Home.pileMin。
/// 兩個子畫面照順序：上面那塊、開始鈕那排（12-23 起出門膠囊也算在這一排裡）。
/// 下面那塊原本留給番茄堆，12-22 起是部落的地面（番茄堆從首頁拿下來了）；算法與代號的名字沒動。
struct HomeIdleStack: Layout {
    /// 下面要留多高。height 是整頁的高，shutter 是開始鈕那排的高，top 是上面那塊至少要的高。
    static func pileRoom(height: CGFloat, shutter: CGFloat, top: CGFloat) -> CGFloat {
        let wanted = height * Tokens.Home.pileShare
        let left = height - shutter - top - Tokens.Home.topBreath * 2
        return max(Tokens.Home.pileMin, min(wanted, left))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width
        let tall = subviews.reduce(Tokens.Home.pileMin) { sum, view in
            sum + view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        }
        return CGSize(width: width ?? .zero, height: proposal.height ?? tall)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        guard subviews.count == 2 else { return }
        let free = ProposedViewSize(width: bounds.width, height: nil)
        let shutter = subviews[1].sizeThatFits(free).height
        let top = subviews[0].sizeThatFits(free).height
        let room = Self.pileRoom(height: bounds.height, shutter: shutter, top: top)
        let shutterTop = bounds.maxY - room - shutter
        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.minY),
            proposal: ProposedViewSize(width: bounds.width, height: shutterTop - bounds.minY)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.minX, y: shutterTop),
            proposal: ProposedViewSize(width: bounds.width, height: shutter)
        )
    }
}
