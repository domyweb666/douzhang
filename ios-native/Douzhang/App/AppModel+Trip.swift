import Foundation

/// 出門紀錄的小本子跟殼的接點：備份與同步帶著它走，開始一顆時記這顆去哪。
extension AppModel {
    var trips: TripBook? {
        cloud.trips
    }

    /// 接上小本子：之後匯出、自動備份、同步都帶著出門紀錄；它每次存檔就讓同步看一次要不要傳。
    func attach(_ book: TripBook) {
        cloud.trips = book
        book.onChange = { [weak self] in self?.cloud.saved() }
    }

    /// 換了一顆就叫（TripWatch）：部落開著就讓村民出門，關著就記這顆留在家。
    /// 兩本都用傳的：從鎖定畫面叫醒的 app 已經有一顆在跑，畫面出來那一刻小本子可能還沒接上（attach）。
    func sendOff(_ trips: TripBook, tribe: TribeBook) {
        guard let run = state.focusRun else { return }
        guard tribe.isOn else {
            trips.stay(run)
            return
        }
        trips.depart(run, state: state, plots: tribe.plots, now: TimeText.nowMillis())
    }
}
