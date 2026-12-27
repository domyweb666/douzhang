import Foundation

/// 鎖定畫面與動態島那張卡的字。擴充不編 Words：這些字由 app 抄進卡片（Core/LivePlan）。
/// 「休息完了」「開始」用原本的 restDone、start。
extension Words {
    /// 響了、還沒收下：卡片上的大字
    static let liveRipe = "到了"
    /// 休息中：倒數旁邊那行；我自己決定的休息不倒數，大字寫這個
    static let liveResting = "休息中"

    // MARK: 鎖定畫面那張卡「夜裡的營火」（詞彙表 2026-12-27 那一節）。份數是規則算好帶進來的，0 就不寫

    static let liveFocusing = "專注中"
    static let liveOpen = "打開來收下"
    /// 休息完的大字
    static let liveAgain = "再來一趟"

    /// 專注中，標籤名後面那一行：「專注中，走完換 45 份」。
    /// 這趟換不到東西（部落關著、今天的物資領完了）只寫「專注中」。
    static func liveFocusNote(gain: Int) -> String {
        gain > 0 ? "\(liveFocusing)，走完換 \(gain) 份" : liveFocusing
    }

    /// 到了，大字下面那一行：「+45 份，打開來收下」；換不到東西只寫「打開來收下」。
    static func liveBellLine(gain: Int) -> String {
        gain > 0 ? "+\(gain) 份，\(liveOpen)" : liveOpen
    }
}
