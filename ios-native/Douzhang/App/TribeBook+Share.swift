import Foundation

/// 擺法從外面進來的兩條路：iCloud 上別台的（take），與匯入檔帶的（hold → adoptHeld）。
extension TribeBook {
    // MARK: 同步

    /// 別台的擺法合進來，逐塊地後改的贏（TribeJoin）。有變才換、才存。
    /// 本機的時刻帶小數、合出來是整毫秒：拿取整過的自己比，只差小數不算有變。
    func take(_ remotes: [TribeSheet]) {
        guard !remotes.isEmpty else { return }
        let mine = sheet
        let merged = TribeJoin.merged(mine, remotes)
        guard merged != TribeJoin.merged(mine, []) else { return }
        adopt(merged)
    }

    // MARK: 匯入

    /// 匯入檔帶的擺法（地塊與樹的狀態）先拿著，等使用者按「換掉」。
    /// 檔裡沒有、讀不懂就是 nil：到時候現有的擺法留著。
    func hold(_ sheet: TribeSheet?) {
        held = sheet
    }

    /// 按了「換掉」：拿著的那份換上去。匯入動到的每一塊（原本有東西的、新的有東西的、拆過的）
    /// 都蓋上現在的時刻：這一份在每一台都是最後改的。沒有拿著東西就什麼都不動。
    /// 樹的狀態是合進來，不是換掉：點過的節點不會因為匯入舊備份而消失。
    /// 每一趟先裝什麼、釘的下一樣也是合進來。
    /// 檔裡只有樹的狀態、沒有地塊：現有的地塊留著（跟檔裡沒有擺法那一欄同一個做法）。
    func adoptHeld(now: Millis) {
        guard let incoming = held else { return }
        held = nil
        var next = sheet
        next.tree = TreeJoin.merged(tree, [incoming.tree])
        next.carry = GroveCarry.joined(next.carry, incoming.carry)
        next.pin = GroveCarry.joined(next.pin, incoming.pin)
        if !incoming.plots.isEmpty {
            next.plots = GroveItem.clean(incoming.plots)
            let touched = Set(plots.keys).union(next.plots.keys).union(marks.keys)
            for index in touched {
                next.marks[index] = TribeJoin.stamp(now, after: marks[index])
            }
        }
        adopt(next)
    }

    /// 取消匯入：拿著的丟掉。
    func dropHeld() {
        held = nil
    }
}
