import Foundation

/// 新手的前兩趟，村民現在要講哪一句（12-25 多米選的「村民帶路」）。
enum TribeStep: Equatable {
    /// 還沒有東西可以蓋：先去專注
    case focus
    /// 收下第一趟、地上從來沒動過：蓋這一樣，價錢是倉庫現在有的份數
    case plant(TribeOffer)
    /// 第一樣蓋好了，下一趟還沒開始
    case next(TribeBuilt)
}

/// 走到哪一步不另外存，每次從紀錄與地塊推算：關掉再開、換手機都停在同一步。純函式。
/// 傳進來的 sheet 是 nil＝不知道地上動沒動過（小本子的原檔讀不懂）：當動過，什麼都不帶。
enum TribeGuide {
    /// 第一樣要蓋哪一種的小東西：最後收下的那趟帶回最多的；那種沒有存貨就用第一個有存貨的。
    /// 拆掉過也算動過（marks 留著拆掉的時刻），樹上點過也算（TribeSheet.isUntouched）。
    static func lead(
        _ sheet: TribeSheet?,
        stocks: [TribeStock],
        gain: TribeGain?
    ) -> TribeGoods? {
        guard let sheet, sheet.isUntouched else { return nil }
        let ready = stocks.filter { $0.balance >= TreeRule.smallLow }
        let last = ready.first { $0.goods == gain?.goods }
        return (last ?? ready.first)?.goods
    }

    /// 第一樣收幾份：有幾份收幾份，最少 smallLow、最多平常的價錢。
    static func price(balance: Int, usual: Int) -> Int {
        min(usual, max(TreeRule.smallLow, balance))
    }

    /// 清單裡 lead 那種物資的小東西換成第一樣的價錢，其他的不動。lead 是 nil 就原封不動。
    static func priced(_ offers: [TribeOffer], lead: TribeGoods?) -> [TribeOffer] {
        guard let lead else { return offers }
        return offers.map { offer in
            guard offer.goods == lead, offer.tier == 0 else { return offer }
            var first = offer
            first.cost = price(balance: offer.balance, usual: offer.cost)
            first.canStart = offer.balance >= first.cost
            first.need = [lead: first.cost]
            first.lack = first.canStart ? [:] : [lead: first.cost - offer.balance]
            return first
        }
    }

    /// 現在是哪一步；不用帶路是 nil。offers 是換過價錢的那一份，land 是每塊地現在怎樣。
    static func step(
        _ state: AppState,
        sheet: TribeSheet?,
        lead: TribeGoods?,
        offers: [TribeOffer],
        land: [TribePlotState]
    ) -> TribeStep? {
        guard let sheet else { return nil }
        guard sheet.isUntouched else { return firstBuilt(state, sheet: sheet, land: land) }
        guard let offer = offers.first(where: { $0.goods == lead && $0.tier == 0 }) else {
            return .focus
        }
        return .plant(offer)
    }

    /// 地上只有一樣、只動過那一塊、是小東西，而且蓋好之後還沒有新的紀錄。
    /// 付滿平常價錢的分不出是不是舊使用者蓋的，所以只有收過一趟的才算。
    private static func firstBuilt(
        _ state: AppState,
        sheet: TribeSheet,
        land: [TribePlotState]
    ) -> TribeStep? {
        guard sheet.tree.isEmpty, sheet.plots.count == 1, sheet.marks.count == 1,
              let (index, plot) = sheet.plots.first, plot.tier == 0,
              let doneAt = plot.doneAt, land.indices.contains(index),
              case let .done(built) = land[index] else { return nil }
        let trips = state.days.values.reduce(0) { $0 + $1.beans.count }
        guard plot.paid < TribeRule.smallCost || trips == 1 else { return nil }
        let isLater = state.days.values.contains { day in
            day.beans.contains { $0.keptAt > doneAt } || day.voids.contains { $0.voidedAt > doneAt }
        }
        return isLater ? nil : .next(built)
    }
}
