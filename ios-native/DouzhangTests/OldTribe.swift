@testable import Douzhang
import Foundation

// 一棵樹以前（1.1.0，ed4db3e）的算法，照抄過來當對照：新的不准比它少。不要跟著新規則改。

/// 從哪一刻起、多幾份。
private struct TreeSince {
    var amount: Int
    var time: Millis
}

/// 點過的節點裡會多給物資的那幾顆，與各自點亮的時刻。
private struct TreeGainPlan {
    /// 每趟多的：標籤編號 → 那條線自己學的
    private var perTrip: [String: TreeSince] = [:]
    /// 每天第一趟的：一個來源一筆。同一位神同一排只算一次，取最早點亮的那個
    private var daily: [String: TreeSince] = [:]

    var isEmpty: Bool {
        perTrip.isEmpty && daily.isEmpty
    }

    init(_ log: TreeLog) {
        for (text, buy) in log.nodes {
            switch TreeKey(text) {
            case let .node(node)?:
                guard let perk = TreeTable.perk(node) else { continue }
                let source = "\(TribeRule.god(node.typeId).rawValue)-\(node.row)"
                add(perk, time: buy.time, typeId: node.typeId, source: source)
            case let .join(kind)?:
                for perk in TreeTable.perks(kind) {
                    add(perk, time: buy.time, typeId: "", source: kind.rawValue)
                }
            case nil:
                continue
            }
        }
    }

    private mutating func add(_ perk: TreePerk, time: Millis, typeId: String, source: String) {
        switch perk {
        case let .perTrip(amount):
            perTrip[typeId] = TreeSince(amount: amount, time: time)
        case let .daily(amount):
            // 合併只會讓時刻變早，所以取早的：加成只會變多
            let old = daily[source]?.time ?? .infinity
            daily[source] = TreeSince(amount: amount, time: min(old, time))
        default:
            break
        }
    }

    /// 這一趟多幾份。只算收下時刻不早於節點點亮時刻的：學會之前的不補發。
    func extra(typeId: String, at time: Millis, isFirst: Bool) -> Int {
        var amount = 0
        if let own = perTrip[typeId], time >= own.time {
            amount += own.amount
        }
        guard isFirst else { return amount }
        for source in daily.values where time >= source.time {
            amount += source.amount
        }
        return amount
    }
}

enum OldTribe {
    static func bonus(_ state: AppState, tree: TreeLog) -> TreeBonus {
        let plan = TreeGainPlan(tree)
        var found = TreeBonus()
        guard !plan.isEmpty else { return found }
        var power: [String: Double] = [:]
        for dayKey in state.days.keys.sorted() {
            let beans = (state.days[dayKey]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            var isFirst = true
            for bean in beans {
                let add = Tribe.minutes(bean)
                let typeId = Tribe.owner(state, bean).id
                let before = power[typeId] ?? 0
                let after = before + Tribe.dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                let gain = TribeRule.whole(after) - TribeRule.whole(before)
                guard add >= TreeRule.bonusMinutes, gain > 0 else { continue }
                let extra = plan.extra(typeId: typeId, at: bean.keptAt, isFirst: isFirst)
                isFirst = false
                guard extra > 0 else { continue }
                found.byBean[Tribe.key(of: bean), default: 0] += extra
                found.byType[typeId, default: 0] += extra
            }
        }
        return found
    }

    /// 每種物資的餘額：一個標籤一份、負的當 0，再照物資相加。
    static func balances(_ state: AppState, sheet: TribeSheet) -> [TribeGoods: Int] {
        let base = Tribe.powerByType(state).mapValues { TribeRule.whole($0) }
        let extra = bonus(state, tree: sheet.tree).byType
        let opened = Tribe.sacks(state).byType
        return state.settings.types.reduce(into: [:]) { sums, type in
            let have = [base, extra, opened].reduce(0) { $0 + ($1[type.id] ?? 0) }
            let left = have + moved(sheet, typeId: type.id)
            sums[Grove.goods(typeId: type.id), default: 0] += max(0, left)
        }
    }

    /// 換進來的減掉地上、樹上、換出去的。
    private static func moved(_ sheet: TribeSheet, typeId: String) -> Int {
        var sum = 0
        for plot in sheet.plots.values where plot.typeId == typeId {
            sum -= max(0, plot.paid)
        }
        for (text, buy) in sheet.tree.nodes where TreeKey(text) != nil {
            sum -= max(0, buy.parts[typeId] ?? 0)
        }
        for swap in sheet.tree.swaps.values {
            sum += swap.into == typeId ? max(0, swap.got) : 0
            sum -= swap.from == typeId ? max(0, swap.gave) : 0
        }
        return sum
    }
}
