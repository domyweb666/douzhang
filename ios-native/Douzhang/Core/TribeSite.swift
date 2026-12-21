import Foundation

/// 正在蓋的那一棟：每條線下一棟自己的進度，跟前幾棟分開算（使用者看到的是「50／300 分鐘」）。
/// 三棟都蓋好的線停在第三棟、蓋滿。
extension TribeLine {
    /// 正在蓋第幾棟（1 到 3）
    var tier: Int {
        min(built + 1, TribeRule.tiers)
    }

    /// 前幾棟一共用掉多少
    private var used: Double {
        tier > 1 ? TribeRule.buildCosts[tier - 2] : 0
    }

    /// 這一棟要幾分鐘
    var cost: Double {
        TribeRule.buildCosts[tier - 1] - used
    }

    /// 這一棟蓋了幾分鐘
    var have: Double {
        done(power: power)
    }

    /// 這一棟蓋到幾成（0 到 1）
    var share: Double {
        share(power: power)
    }

    /// 這條線累計到 power 時，這一棟蓋到幾成。休息畫面要畫收下前後各是幾成
    func share(power: Double) -> Double {
        done(power: power) / cost
    }

    private func done(power: Double) -> Double {
        guard next != .done else { return cost }
        return min(max(power - used, 0), cost)
    }
}

/// 剛收下的那一顆讓房子長高多少。line 是收下之後的樣子。
struct TribeStep: Equatable {
    var line: TribeLine
    /// 那顆幾分鐘
    var minutes: Double
    /// 真的蓋上去幾分鐘：一天有上限，超過的不算
    var gain: Double
    /// 有史以來第一顆：村民點起營火
    var isFirst: Bool

    /// 收下之前這一棟蓋到幾成
    var shareBefore: Double {
        line.share(power: line.power - gain)
    }
}

extension TribeSnapshot {
    /// 收過番茄了：村子有營火
    var hasFire: Bool {
        totalHours > 0
    }

    /// 村子頁那一張「正在蓋」是哪條線：現在用的標籤；它還沒蓋滿、別條線有蓋滿的，先請人收那一棟。
    func site(typeId: String) -> TribeLine? {
        let current = lines.first { $0.id == typeId } ?? lines.first
        if current?.next == .canBuild {
            return current
        }
        return lines.first { $0.next == .canBuild } ?? current
    }
}

extension Tribe {
    /// 最後收下的那顆讓哪一棟長高多少。沒有番茄、那個標籤刪掉了都回 nil。
    static func lastStep(_ state: AppState, built: [String: Int]) -> TribeStep? {
        let beans = sortedBeans(state)
        guard let last = beans.last else { return nil }
        let all = lines(state, power: powerByType(state), built: built)
        guard let line = all.first(where: { $0.id == owner(state, last).id }) else { return nil }
        let today = state.days.values.first { $0.beans.contains(last) }?.beans ?? []
        let added = minutes(last)
        let used = today.reduce(0.0) { $0 + minutes($1) } - added
        return TribeStep(
            line: line,
            minutes: added,
            gain: dayPower(used: used, add: added),
            isFirst: beans.count == 1
        )
    }
}
