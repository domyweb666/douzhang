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
        payCarries(book)
        // 鎖定畫面那張卡的「走完換幾份」：跟首頁那一行、鈴響頁同一個算法；部落關著就不寫
        live.gain = { [weak book] state in
            guard let book, book.isOn, let run = state.focusRun else { return 0 }
            let trip = HomeYield.trip(of: run, typeId: Machine.typeOf(state, run.typeId).id)
            return HomeYield.amount(state, book: book, trip: trip)
        }
    }

    /// 收下之前算這一包先裝什麼。部落關著、小本子還沒接上是空的
    func carryPlan(_ state: AppState, now: Millis) -> [GroveLoad] {
        guard let tribe, tribe.isOn else { return [] }
        return Grove.plan(tribe.shot(state, now: now))
    }

    /// 紀錄已經換好了才叫。小本子還沒接上就先記著是哪一趟，接上那一刻補（payCarries）。
    func carry(_ plan: [GroveLoad], before: AppState) {
        guard let run = before.focusRun, state.days != before.days else { return }
        guard let tribe else {
            owedCarries.append(run.id)
            return
        }
        if tribe.isOn {
            tribe.carry(plan, run: run, before: before, after: state)
        }
    }

    private func payCarries(_ book: TribeBook) {
        let owed = owedCarries
        owedCarries = []
        guard book.isOn else { return }
        owed.forEach { book.carry(tripKey: $0, state: state) }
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
