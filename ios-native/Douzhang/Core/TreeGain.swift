import Foundation

/// 技術多給的物資。跟 Tribe.hauls 同一種寫法：全部從番茄與節點重新算，
/// 不存任何「今天領過了」的狀態，所以刪掉、匯入、同步之後自然是對的。
struct TreeBonus: Equatable {
    /// 標籤 → 份數，給倉庫算餘額
    var byType: [String: Int] = [:]
    /// 番茄編號（Tribe.key(of:)）→ 份數
    var byBean: [String: Int] = [:]
}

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

extension Tribe {
    /// 每一趟多拿幾份。有資格的一趟：收下的、至少 bonusMinutes 分鐘、那趟自己換到的份數大於 0
    /// （超過每日上限的沒有）。每天第一趟：days 的一格是一天，那一格裡照收下時刻第一趟有資格的拿。
    /// 走法跟 powerByType 一模一樣，每日上限才對得上。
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
                let add = minutes(bean)
                let typeId = owner(state, bean).id
                let before = power[typeId] ?? 0
                let after = before + dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                let gain = TribeRule.whole(after) - TribeRule.whole(before)
                guard add >= TreeRule.bonusMinutes, gain > 0 else { continue }
                let extra = plan.extra(typeId: typeId, at: bean.keptAt, isFirst: isFirst)
                isFirst = false
                guard extra > 0 else { continue }
                found.byBean[key(of: bean), default: 0] += extra
                found.byType[typeId, default: 0] += extra
            }
        }
        return found
    }
}
