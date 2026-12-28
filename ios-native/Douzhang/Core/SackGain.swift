import Foundation

/// 開包多帶的物資。全部從番茄重新算，不存「開過了」：刪掉、匯入、同步之後自然是對的。
extension Tribe {
    /// 每一趟開出什麼。有包的一趟跟技術加成同一個資格（TreeGain.swift）：收下的、滿 minMinutes、
    /// 自己換到的份數大於 0。沒有包的趟不算進保底那一串，也不打斷它。
    /// 走法跟 powerByType 一模一樣，每日上限才對得上。
    /// 要把整份紀錄走過一遍：紀錄變了才叫（TribeDesk.refresh、RackSeen），不准在畫面的 body 裡叫；
    /// 紀錄頁要每一趟的等級，拿 PixelRackGot.sacks。
    static func sacks(_ state: AppState) -> SackHauls {
        var found = SackHauls()
        var streak = SackStreak()
        var stars = 0
        var power: [String: Double] = [:]
        // 每一趟都去標籤清單裡找一遍太慢，同一個標籤只找一次
        var owners: [String: String] = [:]
        for dayKey in state.days.keys.sorted() {
            let beans = (state.days[dayKey]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = minutes(bean)
                let typeId = owners[bean.typeId] ?? owner(state, bean).id
                owners[bean.typeId] = typeId
                let before = power[typeId] ?? 0
                let after = before + dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                let base = TribeRule.whole(after) - TribeRule.whole(before)
                let trip = key(of: bean)
                // 同一個編號只有一包：撞號的那一趟不再開一次
                guard base > 0, found.byBean[trip] == nil,
                      let raw = SackRule.grade(minutes: add, roll: SackDice.roll(trip))
                else { continue }
                var open = SackOpen(grade: streak.settle(raw), extra: 0, rare: nil)
                open.extra = SackRule.extra(base: base, grade: open.grade)
                if open.grade == .s {
                    open.rare = rare(at: stars)
                    stars += 1
                }
                found.byBean[trip] = open
                if open.extra > 0 {
                    found.byType[typeId, default: 0] += open.extra
                }
            }
        }
        found.rares = Array(SackRare.allCases.prefix(stars))
        return found
    }

    /// 第幾個 S（0 起）拿哪一樣；都拿過了是 nil。
    private static func rare(at index: Int) -> SackRare? {
        SackRare.allCases.indices.contains(index) ? SackRare.allCases[index] : nil
    }

    /// 每一趟在自己換到的之外多拿的：房子給的加上開包多帶的（番茄編號 → 份數）。
    static func extras(
        _ state: AppState,
        plots: [Int: TribePlot],
        tree: TreeLog,
        sacks: SackHauls
    ) -> [String: Int] {
        let opened = sacks.byBean.mapValues(\.extra).filter { $0.value > 0 }
        return bonus(state, plots: plots, tree: tree).byBean.merging(opened) { $0 + $1 }
    }
}
