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

    /// 收下一趟之後叫：照收下之前的樣子算這一包先裝什麼，記下來。state 給收下之後的，
    /// 裡面把那一趟拿掉再算。記過了、紀錄裡沒有那一趟、滿了、不用先裝（不釘、都好了）就不寫。
    func carry(tripKey: String, state: AppState) {
        guard loads[tripKey] == nil, loads.count < GroveCarry.most else { return }
        var before = state
        guard let dayKey = state.days.keys.sorted().last(where: { key in
            state.days[key]?.beans.contains { Tribe.key(of: $0) == tripKey } ?? false
        }) else { return }
        before.days[dayKey]?.beans.removeAll { Tribe.key(of: $0) == tripKey }
        let next = GroveTally(before, sheet: sheet, hauled: hauled).shot(pin: pinned).next.loads
        guard !next.isEmpty else { return }
        var made = sheet
        made.carry[tripKey] = next
        adopt(made)
    }
}
