import Foundation

/// 出門紀錄從外面進來的兩條路（iCloud 上別台的、匯入檔帶的）。
extension TripBook {
    /// 別台的合進來。有變才換、才存。
    func take(_ remotes: [TripSheet]) {
        guard !remotes.isEmpty else { return }
        let merged = TripJoin.merged(sheet, remotes)
        guard merged != TripJoin.merged(sheet, []) else { return }
        adopt(merged)
    }

    /// 匯入檔帶的先拿著，等使用者按「換掉」。檔裡沒有、讀不懂是 nil：到時候現有的留著。
    func hold(_ sheet: TripSheet?) {
        held = sheet
    }

    /// 按了「換掉」：走跟同步同一條合併，不是整份換掉。番茄換掉之後，對不到番茄的紀錄自然不算。
    /// 每一筆照檔裡原本的時刻比，所以用不到 now；留著是跟 TribeBook 同一個叫法。
    func adoptHeld(now _: Millis) {
        guard let incoming = held else { return }
        held = nil
        take([incoming])
    }

    func dropHeld() {
        held = nil
    }
}
