import Foundation

/// 一棵樹的兩樣：釘下一樣、記一趟的包先裝什麼。
extension TribeBook {
    /// item 給三十樣之一（GroveItem.text）、""（不釘）、GrovePin.auto（讓村民挑）。
    /// 三十樣裡只能釘開了、還沒蓋好的；不行就什麼都不動，回 false。
    @discardableResult
    func pin(_ item: String, now: Millis) -> Bool {
        if !item.isEmpty, item != GrovePin.auto {
            let land = GroveLand(plots: plots, tree: tree)
            guard let found = GroveItem(item), found.tier > 0, found.tier <= land.openRows,
                  land.built[found] == nil else { return false }
        }
        var next = sheet
        next.pin = GroveCarry.pinned(item, now: now, after: pinned)
        adopt(next)
        return true
    }

    /// 收下之後叫，plan 是收下之前畫面照著寫的那一份（Grove.plan）。before、after 是收下前後的紀錄：
    /// 真的多了一趟才記。那一天本來就有同一個編號的不記：記了會連舊的那一趟一起改。
    func carry(_ plan: [GroveLoad], run: FocusRun, before: AppState, after: AppState) {
        let day = Machine.dayKey(of: run)
        let was = before.days[day]?.beans ?? []
        let now = after.days[day]?.beans ?? []
        guard now.count == was.count + 1, let bean = now.last else { return }
        let key = Tribe.key(of: bean)
        guard !was.contains(where: { Tribe.key(of: $0) == key }),
              loads[key] != nil || loads.count < GroveCarry.most else { return }
        keep(loads: plan, tripKey: key)
    }

    /// 那一趟收下時小本子還沒接上（手錶在背景叫醒 app）：事後照那一趟之前的樣子補算。state 給收下之後的，
    /// 裡面把那一趟拿掉再算。記過了、紀錄裡沒有那一趟、滿了、不用先裝（不釘、都好了）就不寫。
    func carry(tripKey: String, state: AppState) {
        guard loads[tripKey] == nil, loads.count < GroveCarry.most else { return }
        var before = state
        guard let dayKey = state.days.keys.sorted().last(where: { key in
            state.days[key]?.beans.contains { Tribe.key(of: $0) == tripKey } ?? false
        }) else { return }
        before.days[dayKey]?.beans.removeAll { Tribe.key(of: $0) == tripKey }
        let next = GroveTally(before, sheet: sheet, hauled: hauled).shot(pin: pinned).next.loads
        keep(loads: next, tripKey: tripKey)
    }
}
