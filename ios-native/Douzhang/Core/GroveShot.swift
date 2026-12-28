import Foundation

/// 樹上一樣現在怎樣：還沒開、開了還不夠、兩種都夠、以前的工地、蓋好了。
enum GroveState: Equatable, Sendable {
    case shut, open, ready, site, built
}

/// 下一樣是誰挑的：自己釘的、村民挑的、選了不釘、三十樣都蓋好。
enum GrovePinHow: Equatable, Sendable {
    case own, auto, off, done
}

/// 樹上的一格。need 是還要付的（沒開的是總價），lack 是其中還差的；蓋好的兩個都是空的。
struct GroveCell: Equatable {
    var item: GroveItem
    var state: GroveState
    var need: [TribeGoods: Int]
    var lack: [TribeGoods: Int]
}

/// 下一樣。不釘、都好了的時候 item 是 nil。
struct GroveNext: Equatable {
    var item: GroveItem?
    var how: GrovePinHow
    var need: [TribeGoods: Int] = [:]
    var lack: [TribeGoods: Int] = [:]

    /// 下一趟的包先裝什麼：缺多的先裝，一樣多照物資的順序。沒有下一樣、都不缺是空的。
    var loads: [GroveLoad] {
        let short = TribeGoods.allCases.compactMap { goods -> GroveLoad? in
            guard let amount = lack[goods], amount > 0 else { return nil }
            return GroveLoad(goods: goods, upto: min(amount, GroveCarry.upto.upperBound))
        }
        return Array(short.stableSorted { -Double($0.upto) }.prefix(GroveCarry.loadsMost))
    }
}

/// 整棵樹現在的樣子，每次重新算。
struct GroveShot: Equatable {
    /// 三十格，照 GroveTable.items 的順序
    var cells: [GroveCell] = []
    var openRows = 1
    var next = GroveNext(item: nil, how: .off)
    /// 蓋得起幾樣（工地不算）
    var ready = 0

    /// 樹開出來的地有幾排（時代給的另外算，兩個取大的）
    var landRows: Int {
        min(TribeRule.gridRows, openRows + 1)
    }

    func cell(_ item: GroveItem) -> GroveCell? {
        cells.first { $0.item == item }
    }
}

extension Grove {
    /// 下一趟的包先裝什麼：收下之前算好、收下之後記。空的就不用記。
    static func plan(_ shot: TribeSnapshot) -> [GroveLoad] {
        shot.grove.next.loads
    }

    /// 這麼多份照這一份先裝什麼分成幾種：首頁那一行、鈴響都用它，跟收下之後算的（spread）是同一個。
    static func shares(_ total: Int, typeId: String, loads: [GroveLoad]) -> [GroveShare] {
        spread(total, typeId: typeId, loads: loads).map { GroveShare(goods: $0.0, amount: $0.1) }
    }

    /// raw 是 Grove.raw 用同一份地塊算的。
    static func shot(land: GroveLand, raw: [TribeGoods: Int], pin: GrovePin?) -> GroveShot {
        let cells = GroveTable.items.map { cell($0, land: land, raw: raw) }
        return GroveShot(
            cells: cells,
            openRows: land.openRows,
            next: next(cells, pin: pin),
            ready: cells.filter { $0.state == .ready }.count
        )
    }

    private static func cell(
        _ item: GroveItem,
        land: GroveLand,
        raw: [TribeGoods: Int]
    ) -> GroveCell {
        let need = land.need(item)
        var lack: [TribeGoods: Int] = [:]
        for (goods, amount) in need {
            // 用真的負數：照顯示的 0 算會少報
            let have = raw[goods] ?? 0
            if amount > have {
                lack[goods] = amount - have
            }
        }
        let state: GroveState = if land.built[item] != nil {
            .built
        } else if land.sites[item] != nil {
            .site
        } else if item.tier > land.openRows {
            .shut
        } else {
            lack.isEmpty ? .ready : .open
        }
        return GroveCell(item: item, state: state, need: need, lack: lack)
    }

    /// 釘的那一樣開了、還沒蓋就是它；不然村民挑差最少的，一樣多照表的順序。
    private static func next(_ cells: [GroveCell], pin: GrovePin?) -> GroveNext {
        let open = cells.filter { $0.state != .shut && $0.state != .built }
        guard !open.isEmpty else { return GroveNext(item: nil, how: .done) }
        if pin?.item.isEmpty == true {
            return GroveNext(item: nil, how: .off)
        }
        let own = pin.flatMap { GroveItem($0.item) }
        if let cell = open.first(where: { $0.item == own }) {
            return GroveNext(item: cell.item, how: .own, need: cell.need, lack: cell.lack)
        }
        let short = open.stableSorted { Double($0.lack.values.reduce(0, +)) }
        let cell = short[0]
        return GroveNext(item: cell.item, how: .auto, need: cell.need, lack: cell.lack)
    }
}
