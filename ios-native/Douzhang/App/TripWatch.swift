import SwiftUI

/// 看著現在是哪一顆，換了就記村民去哪。掛在根上：從鎖定畫面開始的、休息完自動開始的、
/// app 沒開時就開始甚至已經到點的，都會經過這裡（要收下或作廢，畫面一定先出來）。
/// initial 是給畫面出來前就在跑的那一顆；讀檔完成前沒有進行中的一顆，讀完編號變了會再叫。
/// 自成一個 modifier：state 每打一個字就變，不讓整個 app 的 body 跟著重算。
struct TripWatch: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var tribe
    @Environment(TripBook.self) private var trips

    func body(content: Content) -> some View {
        content.onChange(of: model.state.focusRun?.id, initial: true) {
            model.sendOff(trips, tribe: tribe)
        }
    }
}
