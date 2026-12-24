import SwiftUI

/// 鈴響頁上下兩塊怎麼分，都是純函式（PixelBellTests 逐條查）。
enum PixelBellMath {
    /// 半頁最多多高。room 是這一頁多高、ground 是場景的地面原本要多高。
    /// 先讓出地面加一小段天空；讓完剩太少（小手機、字放大）就至少給半頁 sheetShare 成。
    static func sheetMost(room: CGFloat, ground: CGFloat) -> CGFloat {
        guard room.isFinite, room > 0, ground.isFinite else { return 0 }
        let spare = room - ground - Tokens.PixelBell.skyLeast
        return min(room, max(room * Tokens.PixelBell.sheetShare, spare))
    }

    /// 半頁現在露出多高：上來了是整張；還沒上來只露出跟首頁土層一樣高的那一截。
    static func shown(tall: CGFloat, raised: Bool) -> CGFloat {
        raised ? tall : min(tall, Tokens.PixelBell.peek)
    }

    /// 收下之後那種物資倉庫有幾份：跟倉庫自己的算法一樣，進來的減出去的，不會是負的。
    static func stockAfter(earned: Int, spent: Int, amount: Int) -> Int {
        max(0, earned + max(0, amount) - spent)
    }
}

/// 這趟收下會換到什麼：鈴響頁半頁要的那幾個數字。
struct PixelBellGain: Equatable {
    var goods: TribeGoods
    var amount: Int
    /// 收下之後那種物資倉庫有幾份；那個標籤沒有倉庫（標籤刪掉了）是 nil，那一句不顯示
    var stock: Int?

    /// 用部落自己的算法試算（HomeYield，每日上限與技術多給的都算進去）。
    /// 延長過的那一段也算：收下時這一趟的分鐘數是原本的長度加延長的。
    /// 算出 0 份（今天的物資領完了）回 nil，那一塊整個不顯示。
    static func find(
        _ state: AppState,
        run: FocusRun,
        tree: TreeLog,
        stocks: [TribeStock]
    ) -> PixelBellGain? {
        let type = Machine.typeOf(state, run.typeId)
        let trip = HomeYield.Trip(
            typeId: type.id,
            len: run.len + run.flowMin,
            dayKey: Machine.dayKey(of: run),
            keptAt: run.endAt
        )
        let amount = HomeYield.amount(state, tree: tree, trip: trip)
        guard amount > 0 else { return nil }
        let after = stocks.first { $0.id == type.id }.map { stock in
            PixelBellMath.stockAfter(earned: stock.earned, spent: stock.spent, amount: amount)
        }
        return PixelBellGain(
            goods: TribeRule.goods(TribeRule.god(type.id)),
            amount: amount,
            stock: after
        )
    }
}

/// 鈴響頁的上下兩塊：第一個是場景的窗（從最上面到半頁的上緣），第二個是半頁（貼著底）。
/// 半頁照內容的高度，最多 PixelBellMath.sheetMost；內容更高由半頁裡面自己捲。
/// raised 從 false 變 true：半頁從只露出一截變成整張上來，場景的窗跟著從下面縮上去。
/// 外面用動畫包住那一次改變，兩塊的框就一起補間（場景往上推、半頁上來）。
struct PixelBellStack: Layout {
    var raised: Bool
    var displayScale: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews _: Subviews,
        cache _: inout ()
    ) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        guard subviews.count == 2 else { return }
        let ground = PixelFieldLayout.naturalGround(width: bounds.width, displayScale: displayScale)
        let most = PixelBellMath.sheetMost(room: bounds.height, ground: ground)
        let wish = subviews[1].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
        let tall = min(wish.height, most)
        let split = bounds.maxY - PixelBellMath.shown(tall: tall, raised: raised)
        subviews[0].place(
            at: bounds.origin,
            proposal: ProposedViewSize(width: bounds.width, height: max(0, split - bounds.minY))
        )
        subviews[1].place(
            at: CGPoint(x: bounds.minX, y: split),
            proposal: ProposedViewSize(width: bounds.width, height: tall)
        )
    }
}

/// 鈴響頁後面的場景：跟首頁同一個部落（TribeYard），只看不能點、讀屏略過。
/// 整塊固定 tall 這麼高、貼著窗的下緣：半頁上來時窗從下面縮上去，場景整個往上推、不重畫；
/// 推出窗外的天空裁掉。窗往上鋪到狀態列後面。地平線跟首頁同一個算法（HomeSkyline），
/// 地面是原本的大小。部落在設定裡關掉就只鋪中階的羊皮紙。
/// 外面要先用 environment 給一份 TribeDesk（BellScreen 自己拿的那一份）。
struct PixelBellScene: View {
    var tall: CGFloat
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Group {
            if let book, book.isOn {
                Color.clear.overlay(alignment: .bottom) { yard }
            } else {
                Tokens.Pixel.parch
            }
        }
        .clipped()
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var yard: some View {
        GeometryReader { proxy in
            // 場景往上推之後太陽只剩一角露在狀態列後面：放到這一塊的最上緣外面，不露出來
            TribeYard(
                horizonY: horizon(proxy.size),
                paused: false,
                locked: true,
                clockFoot: CGFloat.zero
            )
        }
        .frame(height: tall)
    }

    private func horizon(_ size: CGSize) -> CGFloat {
        HomeSkyline.horizon(
            sky: .zero,
            height: size.height,
            ground: PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale)
        )
    }
}
