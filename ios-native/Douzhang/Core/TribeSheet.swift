import Foundation

/// 要帶出門的擺法（備份、同步）：地塊，加每塊地最後一次動（動工、送、拆、匯入）的時刻（整毫秒）。
/// marks 有、plots 沒有的那一塊＝那個時刻拆掉了。兩邊都沒有＝這台對那塊地沒意見。
struct TribeSheet: Equatable, Sendable {
    var plots: [Int: TribePlot] = [:]
    var marks: [Int: Millis] = [:]

    /// 沒動過部落：沒有地塊，也沒有拆過的紀錄。
    var isEmpty: Bool {
        plots.isEmpty && marks.isEmpty
    }
}
