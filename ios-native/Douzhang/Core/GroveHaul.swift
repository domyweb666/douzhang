import Foundation

/// 收下的一趟，算物資要看的那幾樣。走一遍紀錄排好，之後的都從這一串算。
struct GroveTrip: Equatable {
    /// Tribe.key(of:)
    var key: String
    var time: Millis
    var typeId: String
    /// 自己換到幾份（已套每日上限）、開包多帶幾份
    var base: Int
    var extra: Int
    /// 拿得到房子給的：滿十分鐘而且換到東西
    var isLong: Bool
    /// 那天第一趟拿得到的
    var isFirst: Bool
}

/// 房子給的物資，與以前點過的技術給的。同一棟給的只算一次、時刻取早的：
/// 退回節點之後，以前賺的不會變少。
private struct GroveSources {
    private var daily: [GroveItem: Millis] = [:]
    private var perTrip: [GroveItem: Millis] = [:]
    /// 以前學的「每趟多幾份」只給那個標籤的趟
    private var lines: [String: (item: GroveItem, time: Millis)] = [:]

    init(land: GroveLand, tree: TreeLog) {
        for (item, time) in land.built {
            for perk in GroveTable.perks(item) {
                switch perk {
                case .daily: daily[item] = time
                case .perTrip: perTrip[item] = time
                default: break
                }
            }
        }
        for (text, buy) in tree.nodes {
            guard let key = TreeKey(text) else { continue }
            addOld(key, time: buy.time)
        }
    }

    /// 以前點過的裡面會多給物資的：記成現在給同一份的那一棟。
    private mutating func addOld(_ key: TreeKey, time: Millis) {
        guard case let .node(node) = key else {
            if key == .join(.almanac) {
                addDaily(GroveItem(god: .stars, tier: TreeRule.joinRow + 1), time: time)
            }
            return
        }
        let item = GroveItem(god: TribeRule.god(node.typeId), tier: node.row + 1)
        switch TreeTable.perk(node) {
        case .daily?: addDaily(item, time: time)
        case .perTrip?: lines[node.typeId] = (item, time)
        default: break
        }
    }

    private mutating func addDaily(_ item: GroveItem, time: Millis) {
        daily[item] = min(daily[item] ?? .infinity, time)
    }

    /// 這一趟多幾份。只算收下時刻不早於蓋好（學會）那一刻的。
    func bonus(_ trip: GroveTrip) -> Int {
        guard trip.isLong else { return 0 }
        var count = perTrip.values.filter { trip.time >= $0 }.count
        if let line = lines[trip.typeId], trip.time >= line.time {
            // 那一棟已經算過就不再加
            let isGiven = perTrip[line.item].map { trip.time >= $0 } ?? false
            count += isGiven ? 0 : 1
        }
        let more = count * GroveTable.perTrip
        guard trip.isFirst else { return more }
        return more + daily.values.filter { trip.time >= $0 }.count * GroveTable.daily
    }
}

extension Grove {
    /// 走法跟 Tribe.powerByType 一模一樣：日期鍵由小到大、同一天照收下時刻、每日上限用 dayPower，
    /// 取整數在那個標籤的累計上取。刪掉的標籤也算：它蓋過的房子照樣扣，賺的不算就會變負的。
    static func trips(_ state: AppState, sacks: SackHauls) -> [GroveTrip] {
        var found: [GroveTrip] = []
        var owners: [String: String] = [:]
        var power: [String: Double] = [:]
        // 撞號的兩趟只有一包（Tribe.sacks）：拿過就拿掉
        var opened = sacks.byBean
        for dayKey in state.days.keys.sorted() {
            let beans = (state.days[dayKey]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            var isFirst = true
            for bean in beans {
                let add = Tribe.minutes(bean)
                let typeId = owners[bean.typeId] ?? Tribe.owner(state, bean).id
                owners[bean.typeId] = typeId
                let before = power[typeId] ?? 0
                let after = before + Tribe.dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                let base = max(0, TribeRule.whole(after) - TribeRule.whole(before))
                let isLong = add >= TreeRule.bonusMinutes && base > 0
                let key = Tribe.key(of: bean)
                found.append(GroveTrip(
                    key: key,
                    time: bean.keptAt,
                    typeId: typeId,
                    base: base,
                    extra: opened.removeValue(forKey: key)?.extra ?? 0,
                    isLong: isLong,
                    isFirst: isLong && isFirst
                ))
                isFirst = isFirst && !isLong
            }
        }
        return found
    }

    /// 每一趟房子給幾份，跟 trips 一樣的順序。
    static func bonuses(_ trips: [GroveTrip], land: GroveLand, tree: TreeLog) -> [Int] {
        let sources = GroveSources(land: land, tree: tree)
        return trips.map { sources.bonus($0) }
    }

    /// 一趟的份數分成哪幾種：照記的先裝，裝不完的進標籤原本那種。加起來一定等於 total。
    static func spread(
        _ total: Int,
        typeId: String,
        loads: [GroveLoad]
    ) -> [(TribeGoods, Int)] {
        var found: [(TribeGoods, Int)] = []
        var left = max(0, total)
        func pour(_ goods: TribeGoods, _ amount: Int) {
            guard amount > 0 else { return }
            left -= amount
            if let index = found.firstIndex(where: { $0.0 == goods }) {
                found[index].1 += amount
            } else {
                found.append((goods, amount))
            }
        }
        for load in loads {
            pour(load.goods, min(left, load.upto))
        }
        pour(goods(typeId: typeId), left)
        return found
    }

    /// 每種物資進來的減出去的，可能是負的（畫面當 0，算還差幾份要用真的）。
    static func raw(
        _ trips: [GroveTrip],
        sheet: TribeSheet,
        land: GroveLand,
        hauled: [String: Int] = [:]
    ) -> [TribeGoods: Int] {
        let more = bonuses(trips, land: land, tree: sheet.tree)
        return flow(trips, more: more, sheet: sheet, hauled: hauled).raw
    }

    /// 倉庫的進出。以前點亮節點付的不扣，這就是全額退回。
    /// hauled 是以前地圖搬回來的（標籤 → 份數）。carry 只照每一趟的編號查，不整份走。
    static func flow(
        _ trips: [GroveTrip],
        more: [Int],
        sheet: TribeSheet,
        hauled: [String: Int]
    ) -> GroveFlow {
        var flow = GroveFlow()
        for (trip, bonus) in zip(trips, more) {
            let total = trip.base + trip.extra + bonus
            guard let loads = sheet.carry[trip.key] else {
                flow.into[goods(typeId: trip.typeId), default: 0] += total
                continue
            }
            for (goods, amount) in spread(total, typeId: trip.typeId, loads: loads) {
                flow.into[goods, default: 0] += amount
            }
        }
        for (typeId, amount) in hauled {
            flow.into[goods(typeId: typeId), default: 0] += max(0, amount)
        }
        for plot in sheet.plots.values {
            for (goods, amount) in paid(plot) {
                flow.out[goods, default: 0] += amount
            }
        }
        for swap in sheet.tree.swaps.values {
            let from = goods(word: swap.from)
            let into = goods(word: swap.into)
            // 以前自訂標籤換自訂標籤：現在是同一種，整筆不算
            guard from != into else { continue }
            flow.out[from, default: 0] += max(0, swap.gave)
            flow.into[into, default: 0] += max(0, swap.got)
        }
        return flow
    }

    /// 這塊地付了哪幾種、各幾份。
    static func paid(_ plot: TribePlot) -> [TribeGoods: Int] {
        guard plot.item != nil else { return [goods(typeId: plot.typeId): max(0, plot.paid)] }
        var found: [TribeGoods: Int] = [:]
        for (word, amount) in plot.parts ?? [:] {
            guard let goods = TribeGoods(rawValue: word) else { continue }
            found[goods] = amount
        }
        return found
    }
}

/// 每種物資一共進來幾份、出去幾份。
struct GroveFlow: Equatable {
    var into: [TribeGoods: Int] = [:]
    var out: [TribeGoods: Int] = [:]

    var raw: [TribeGoods: Int] {
        TribeGoods.allCases.reduce(into: [:]) { sums, goods in
            sums[goods] = (into[goods] ?? 0) - (out[goods] ?? 0)
        }
    }
}

/// 紀錄走一遍、地上看一遍算出來的那幾樣。一次算好往下傳，不要各自再走一遍。
struct GroveTally {
    let sacks: SackHauls
    let trips: [GroveTrip]
    /// 每一趟房子給幾份，跟 trips 一樣的順序
    let more: [Int]
    let land: GroveLand
    let flow: GroveFlow

    init(_ state: AppState, sheet: TribeSheet, hauled: [String: Int] = [:]) {
        sacks = Tribe.sacks(state)
        trips = Grove.trips(state, sacks: sacks)
        land = GroveLand(plots: sheet.plots, tree: sheet.tree)
        more = Grove.bonuses(trips, land: land, tree: sheet.tree)
        flow = Grove.flow(trips, more: more, sheet: sheet, hauled: hauled)
    }

    func shot(pin: GrovePin?) -> GroveShot {
        Grove.shot(land: land, raw: flow.raw, pin: pin)
    }
}
