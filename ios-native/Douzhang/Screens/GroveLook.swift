import Foundation

/// 樹頁要畫的東西，從算好的那一份（TribeSnapshot）變出來。純函式，不碰畫面。
/// 說明卡那顆鈕是哪一種；蓋好的沒有鈕。
enum GroveAsk: Equatable {
    /// 去選地、釘住、送物資到以前的工地
    case plant, pin, send
    /// 已經釘住、還不夠（灰）
    case pinned
    /// 還沒開：前一排是第幾排（灰）
    case shut(Int)

    var isActive: Bool {
        switch self {
        case .plant, .pin, .send: true
        case .pinned, .shut: false
        }
    }

    /// canGive 是這個工地現在送得出幾份；一份都送不出時跟別的一樣可以釘，包才會先帶它缺的。
    static func make(_ cell: GroveCell, next: GroveNext, canGive: Int) -> GroveAsk? {
        switch cell.state {
        case .built:
            return nil
        case .shut:
            return .shut(cell.item.tier - 1)
        case .ready:
            return .plant
        case .site where canGive > 0:
            return .send
        case .site, .open:
            return next.how == .own && next.item == cell.item ? .pinned : .pin
        }
    }
}

/// 一種物資的進度條。
struct GroveNeedLook: Equatable, Identifiable {
    var goods: TribeGoods
    var name: String
    var tail: String
    /// 有了幾成（0 到 1）
    var share: Double

    var id: TribeGoods {
        goods
    }

    /// 照物資的順序。蓋好的是空的。
    static func list(need: [TribeGoods: Int], lack: [TribeGoods: Int]) -> [GroveNeedLook] {
        TribeGoods.allCases.compactMap { goods in
            guard let want = need[goods], want > 0 else { return nil }
            let short = lack[goods] ?? 0
            return GroveNeedLook(
                goods: goods,
                name: WordsTribe.goodsName(goods),
                tail: WordsGrove.progress(need: want, lack: short),
                // 差的用真的負數算，可能比要的還多
                share: Double(max(0, want - short)) / Double(want)
            )
        }
    }
}

/// 一格。
struct GroveCellLook: Equatable, Identifiable {
    var item: GroveItem
    var state: GroveState
    var name: String
    var under: String
    /// 左上的小牌：釘、挑
    var tag: String?
    var color: TomatoColor
    /// 以前的工地蓋到幾成；不是工地是 nil
    var share: Double?
    /// 金框：現在就能蓋、或工地的物資夠了
    var isGold: Bool
    var isPicked: Bool
    var spoken: String

    var id: GroveItem {
        item
    }
}

/// 一排。
struct GroveRowLook: Equatable, Identifiable {
    var tier: Int
    var title: String
    var note: String?
    var cells: [GroveCellLook]

    var id: Int {
        tier
    }
}

enum GroveLook {
    static func rows(_ shot: TribeSnapshot, picked: GroveItem?) -> [GroveRowLook] {
        let grove = shot.grove
        return (1 ... TribeRule.tiers).map { tier in
            let cells = grove.cells.filter { $0.item.tier == tier }
            return GroveRowLook(
                tier: tier,
                title: WordsGrove.rank(tier),
                note: WordsGrove.rankNote(
                    tier,
                    isOpen: tier <= grove.openRows,
                    built: cells.filter { $0.state == .built }.count
                ),
                cells: cells.map { cell($0, shot: shot, picked: picked) }
            )
        }
    }

    static func cell(
        _ cell: GroveCell,
        shot: TribeSnapshot,
        picked: GroveItem?
    ) -> GroveCellLook {
        let how = shot.grove.next.item == cell.item ? shot.grove.next.how : nil
        let site = cell.state == .site ? site(cell.item, in: shot)?.built : nil
        return GroveCellLook(
            item: cell.item,
            state: cell.state,
            name: WordsTribe.thingName(cell.item.god, tier: cell.item.tier),
            under: WordsGrove.under(cell),
            tag: how.map { $0 == .own ? WordsGrove.tagOwn : WordsGrove.tagAuto },
            color: color(cell.item, in: shot),
            share: site?.share,
            isGold: cell.state == .ready || (cell.state == .site && cell.lack.isEmpty),
            isPicked: picked == cell.item,
            spoken: WordsGrove.spoken(cell, how: how)
        )
    }

    /// 以前的工地在哪一塊地。
    static func site(
        _ item: GroveItem,
        in shot: TribeSnapshot
    ) -> (plot: Int, built: TribeBuilt)? {
        for (index, state) in shot.plots.enumerated() {
            if case let .site(built) = state, built.god == item.god, built.tier == item.tier {
                return (index, built)
            }
        }
        return nil
    }

    /// 地上有這一棟就跟地上同一個顏色；還沒蓋的照給這種物資的標籤。
    private static func color(_ item: GroveItem, in shot: TribeSnapshot) -> TomatoColor {
        for state in shot.plots {
            switch state {
            case let .site(built), let .done(built):
                if built.god == item.god, built.tier == item.tier {
                    return built.color
                }
            case .locked, .empty:
                continue
            }
        }
        return shot.stocks.first { $0.god == item.god }?.color ?? .red
    }
}
