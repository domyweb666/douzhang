import SwiftUI

/// 首頁「下一樣」那一顆的位子（GG2）：在「這趟換什麼」那一行下面，待機、休息、專注中同一個位置。
/// 講這個標籤那條線的下一棟房子還差幾份、這趟走完剩幾份（TribeGoal）。休息時算的是下一趟。
/// 不出現、也不佔位子的時候：部落關掉、還沒算好、新手村民還在帶路（TribeSnapshot.step 有值）、
/// 沒有下一樣（五棟都蓋好、標籤刪掉了）、這趟算出來換 0 份（上面那一行也不顯示）。
/// 鈴響時它還在 HomeFocus 裡佔著位子（HomeRunPage 把整塊藏起來）：響的那一刻地平線不會跳。
struct HomeGoalSlot: View {
    var type: TagType
    var len: Double
    /// 計時中的那一趟；待機與休息是 nil
    var run: FocusRun?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        if let book, book.isOn, let shot = desk?.snapshot, shot.step == nil {
            let amount = found(tree: book.tree)
            if amount > 0, let goal = TribeGoal.find(shot, typeId: type.id, gain: amount) {
                HomeGoalChip(goal: goal, color: type.color)
                    // 正在開包：面板比這顆高一點，會露出一截。位子留著，地平線才不會跳
                    .opacity(desk?.sack == nil ? 1 : 0)
                    .animation(Tokens.Motion.transition, value: desk?.sack == nil)
                    .padding(.top, Tokens.Cellar.goalTop)
                    .padding(.bottom, Tokens.Cellar.goalBottom)
                    .background {
                        GeometryReader { proxy in
                            Color.clear
                                .preference(key: HomeGoalTallKey.self, value: proxy.size.height)
                        }
                    }
            }
        }
    }

    /// 這趟走完會換到幾份：跟上面「換什麼」那一行同一個算法（HomeYieldLine），兩行的數字才對得上。
    private func found(tree: TreeLog) -> Int {
        if let run {
            let trip = HomeYield.trip(of: run, typeId: type.id)
            return HomeYield.amount(model.state, tree: tree, trip: trip)
        }
        let trip = HomeYield.Trip(
            typeId: type.id,
            len: len,
            dayKey: model.todayKey,
            keptAt: TimeText.nowMillis() + len * Params.msPerMinute
        )
        return HomeYield.amount(model.state, tree: tree, trip: trip)
    }
}

/// 那一顆的樣子：亮階紙的細線像素框，下一棟的小圖加一句。只是標示，不收點擊；
/// 讀屏把整顆念成一句，就是畫面那句。
struct HomeGoalChip: View {
    var goal: TribeGoal
    var color: TomatoColor

    var body: some View {
        let name = WordsTribe.buildingName(goal.god, tier: goal.tier)
        let text = WordsPixelHome.goalLine(name: name, lack: goal.lack, left: goal.left)
        HStack(spacing: Tokens.Cellar.goalGap) {
            PixelIcon(
                god: goal.god,
                tier: goal.tier,
                color: color,
                built: true,
                size: Tokens.Cellar.goalIcon
            )
            Text(text)
                .font(Tokens.Cellar.goalFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Cellar.goalShrink)
        }
        .padding(.horizontal, Tokens.Cellar.goalPad)
        .frame(minHeight: Tokens.Cellar.goalTall)
        .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}
