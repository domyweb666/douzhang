import SwiftUI

/// 首頁「下一樣」那一顆的位子：在「這趟帶回什麼」那一行下面，待機、休息、專注中同一個位置、同一句（LL 規格 4.2）。
/// 待機與休息可以點：蓋得起的直接去選地，其他的開樹頁停在那一樣。專注中與鈴響不收點擊。
/// 不出現、也不佔位子的時候：部落關掉、還沒算好、新手村民還在帶路（TribeSnapshot.step 有值）。
/// 鈴響時它還在 HomeFocus 裡佔著位子（HomeRunPage 把整塊藏起來），鈴響頁在同一個位置放一樣的：
/// 響的那一刻地平線不會跳。
struct HomeGoalSlot: View {
    var type: TagType
    /// 待機與休息
    var isLive = false
    /// 點了蓋得起的、進了選地：休息那頁沒有地，要接著開整頁部落
    var onPlant: () -> Void = {}
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        if let book, book.isOn, let desk, let shot = desk.snapshot, shot.step == nil {
            let goal = GroveGoal(shot.grove.next)
            let isOpening = desk.sack != nil
            chip(goal, desk: desk)
                // 正在開包：面板比這顆高一點，會露出一截。位子留著，地平線才不會跳
                .opacity(isOpening ? 0 : 1)
                .animation(Tokens.Motion.transition, value: isOpening)
                .allowsHitTesting(isLive && !isOpening)
                .background {
                    GeometryReader { proxy in
                        Color.clear
                            .preference(key: HomeGoalTallKey.self, value: proxy.size.height)
                    }
                }
        }
    }

    @ViewBuilder private func chip(_ goal: GroveGoal, desk: TribeDesk) -> some View {
        if isLive {
            Button {
                if desk.follow(goal) {
                    onPlant()
                }
            } label: {
                plate(goal)
                    .contentShape(Rectangle())
            }
            .buttonStyle(FadeStyle())
            .accessibilityLabel(WordsPixelHome.goal(goal))
            .accessibilityHint(WordsPixelHome.goalHint(goal))
        } else {
            plate(goal)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(WordsPixelHome.goal(goal))
        }
    }

    /// 上下的留白算在按得到的範圍裡：框本身比 44 點矮一點。
    private func plate(_ goal: GroveGoal) -> some View {
        GroveGoalPlate(goal: goal, color: type.color)
            .padding(.top, Tokens.Cellar.goalTop)
            .padding(.bottom, Tokens.Cellar.goalBottom)
            .frame(minHeight: Tokens.Shape.tapMin)
    }
}
