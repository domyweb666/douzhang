import Foundation

/// 要帶出門的擺法（備份、同步）：地塊，加每塊地最後一次動（動工、送、拆、搬、匯入）的時刻（整毫秒）。
/// marks 有、plots 沒有的那一塊＝那個時刻拆掉了。兩邊都沒有＝這台對那塊地沒意見。
/// 樹的狀態（點過的節點、換物資的紀錄）也在這一份裡，跟著走同一條路（2026-12-24）。
/// 每一趟先裝什麼、釘的下一樣也是（2026-12-28，存檔第 4 版）。
struct TribeSheet: Equatable, Sendable {
    var plots: [Int: TribePlot] = [:]
    var marks: [Int: Millis] = [:]
    var tree = TreeLog()
    /// 哪一趟先裝哪種物資到幾份，鍵是 Tribe.key(of:)。沒有的那一趟全部是標籤原本那種
    var carry: [String: [GroveLoad]] = [:]
    var pin: GrovePin?

    /// 傳不傳、備份插不插看這個：什麼都沒有才是空的。沒蓋東西但點過節點、收過一趟的照樣要帶。
    var isEmpty: Bool {
        isUntouched && carry.isEmpty && pin == nil
    }

    /// 新手帶路看這個：地上與樹上從來沒動過。不看 carry、pin：
    /// 第一趟收下就會記 carry，那時候還是新手。
    var isUntouched: Bool {
        plots.isEmpty && marks.isEmpty && tree.isEmpty
    }
}
