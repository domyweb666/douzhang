import Foundation
import Observation

/// 樹頁共用的那一份：開著沒，還有把蓋好的房子搬到別塊地、換物資。
/// 掛在 TribeDesk 底下（TribeDesk.tree）。首頁與整頁部落各掛一個樹頁，開關只有這一份，才不會兩邊各開各的。
/// 樹頁選著哪一樣（treeItem）、要選地蓋哪一樣（planting）在 TribeDesk。
@MainActor
@Observable
final class TreeDesk {
    var isOpen = false
    /// 選地模式：要搬哪一塊地上的
    var moving: Int?

    /// 開始計時、響了、部落關掉：樹頁與選地模式都收。有值才清，不多叫畫面重算。
    func closeAll() {
        if isOpen {
            isOpen = false
        }
        if moving != nil {
            moving = nil
        }
    }

    // MARK: 會花物資的動作（成功失敗都整份重算一次：失敗多半是畫面拿著舊的）

    /// 換物資：拿 got 份（TreeSwapLot）。
    func swap(
        from: String,
        to target: String,
        got: Int,
        at bench: TreeBench,
        now: Millis
    ) -> Result<TreeDone, TribeFail> {
        let state = bench.state
        let result = bench.book.swap(from: from, to: target, got: got, state: state, now: now)
        bench.refresh(now: now)
        return result
    }
}

/// 樹上的動作要用到的那幾樣，包成一份傳（畫面從環境值拿齊了才給）。
@MainActor
struct TreeBench {
    var desk: TribeDesk
    var state: AppState
    var book: TribeBook
    var trips: TripBook?

    /// 整份重算。出門紀錄要帶：以前地圖搬回來的物資算在餘額裡。
    func refresh(now: Millis) {
        desk.refresh(state, book: book, trips: trips, now: now)
    }
}
