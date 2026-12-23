import Foundation

/// 要帶出門的擺法（備份、同步）：地塊，加每塊地最後一次動（動工、送、拆、搬、匯入）的時刻（整毫秒）。
/// marks 有、plots 沒有的那一塊＝那個時刻拆掉了。兩邊都沒有＝這台對那塊地沒意見。
/// 樹的狀態（點過的節點、換物資的紀錄）也在這一份裡，跟著走同一條路（2026-12-24）。
struct TribeSheet: Equatable, Sendable {
    var plots: [Int: TribePlot] = [:]
    var marks: [Int: Millis] = [:]
    var tree = TreeLog()

    /// 沒動過部落：沒有地塊、沒有拆過的紀錄，樹上也沒點過、沒換過。
    /// 沒蓋東西但點過節點的不算空的，照樣要傳。
    var isEmpty: Bool {
        plots.isEmpty && marks.isEmpty && tree.isEmpty
    }
}
