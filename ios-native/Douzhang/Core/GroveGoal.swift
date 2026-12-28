import Foundation

/// 「下一樣」現在要講哪一種（LL 規格 4.2）：首頁大時間下面那一顆、開包面板下面那塊小牌共用。
/// 哪一樣、還差什麼都照 GroveNext，這裡不另外算。
enum GroveGoal: Equatable, Sendable {
    /// 還差哪幾種、各幾份：照物資的順序，只留真的還差的
    case short(GroveItem, [GroveShare])
    /// 兩種都夠了（以前的工地是手上的夠蓋完它）
    case ready(GroveItem)
    /// 選了不釘
    case pick
    /// 三十樣都蓋好
    case done

    init(_ next: GroveNext) {
        guard let item = next.item else {
            self = next.how == .done ? .done : .pick
            return
        }
        let lack = GroveShare.list(next.lack)
        self = lack.isEmpty ? .ready(item) : .short(item, lack)
    }

    var item: GroveItem? {
        switch self {
        case let .short(item, _), let .ready(item): item
        case .pick, .done: nil
        }
    }

    var isReady: Bool {
        if case .ready = self {
            return true
        }
        return false
    }
}

extension GroveShare {
    /// 照物資的順序排好，0 份的不列。
    static func list(_ amounts: [TribeGoods: Int]) -> [GroveShare] {
        TribeGoods.allCases.compactMap { goods in
            guard let amount = amounts[goods], amount > 0 else { return nil }
            return GroveShare(goods: goods, amount: amount)
        }
    }

    /// 數到第 count 份時每一種各到幾份：前面那幾種先滿。物資條（TribeOwing）也是這個先後，兩邊才對得上。
    static func filled(_ shares: [GroveShare], count: Int) -> [GroveShare] {
        var left = max(0, count)
        return shares.map { share in
            let amount = min(left, share.amount)
            left -= amount
            return GroveShare(goods: share.goods, amount: amount)
        }
    }
}

extension TribeGain {
    /// 這趟一共帶回哪幾種、各幾份：面板那兩行合起來，加起來是 amount。
    var shares: [GroveShare] {
        var found: [GroveShare] = []
        for share in sure + more {
            if let index = found.firstIndex(where: { $0.goods == share.goods }) {
                found[index].amount += share.amount
            } else {
                found.append(share)
            }
        }
        return found.isEmpty ? [GroveShare(goods: goods, amount: amount)] : found
    }
}
