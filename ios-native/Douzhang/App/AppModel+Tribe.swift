import Foundation

/// 部落的擺法跟著備份與同步走的接點。小本子是 DouzhangApp 的，開 app 時接上來一次；
/// 沒接（測試、畫面還沒出來就被叫醒）就是 nil，備份與同步照舊只有番茄。
extension AppModel {
    var tribe: TribeBook? {
        cloud.tribe
    }

    /// 接上小本子：之後匯出、自動備份、同步都帶著擺法；它每次存檔就讓同步看一次要不要傳。
    func attach(_ book: TribeBook) {
        cloud.tribe = book
        book.onChange = { [weak self] in self?.cloud.saved() }
        // 鎖定畫面那張卡的「走完換幾份」：跟首頁那一行、鈴響頁同一個算法；部落關著就不寫
        live.gain = { [weak book] state in
            guard let book, book.isOn, let run = state.focusRun else { return 0 }
            let trip = HomeYield.trip(of: run, typeId: Machine.typeOf(state, run.typeId).id)
            return HomeYield.amount(state, tree: book.tree, trip: trip)
        }
    }

    /// 要匯出、要自動備份的字加上部落與出門紀錄那兩欄。
    /// 哪一本沒接、是空的，或原文讀不懂，就不加那一欄。
    func withBooks(_ text: String) -> String {
        var next = text
        if let tribe {
            next = BackupTribe.spliced(next, sheet: tribe.sheet)
        }
        if let trips {
            next = BackupTrips.spliced(next, sheet: trips.sheet)
        }
        return next
    }
}
