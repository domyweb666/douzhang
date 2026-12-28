@testable import Douzhang
import Foundation

/// 一棵樹（2026-12-29）之後部落測試共用的短寫法：只幫忙把一份擺法包起來，算的都是 app 自己的。
extension TribeSnapshot {
    /// 這個標籤給的那種物資的倉庫。
    func stock(_ typeId: String) -> TribeStock? {
        stocks.first { $0.goods == Grove.goods(typeId: typeId) }
    }

    /// 清單上的一列：給 GroveItem.text，例如 "forge:1"。
    func offer(_ text: String) -> TribeOffer? {
        offers.first { $0.id == text }
    }
}

extension Grove {
    /// 這一份擺法沒有花掉任何物資。
    static func paidNothing(_ sheet: TribeSheet) -> Bool {
        GroveTally(Store.blank(), sheet: sheet).flow.out.values.allSatisfy { $0 == 0 }
    }
}

extension Tribe {
    static func lastGain(_ state: AppState, tree: TreeLog = TreeLog()) -> TribeGain? {
        let sheet = TribeSheet(tree: tree)
        return lastGain(state, tally: GroveTally(state, sheet: sheet), sheet: sheet)
    }
}

extension TribeLand {
    static func stocks(
        _ state: AppState,
        plots: [Int: TribePlot],
        hauled: [String: Int] = [:]
    ) -> [TribeStock] {
        let tally = GroveTally(state, sheet: TribeSheet(plots: plots), hauled: hauled)
        return stocks(state, flow: tally.flow)
    }

    static func sources(
        _ state: AppState,
        plots: [Int: TribePlot],
        at plot: Int
    ) -> [TribeSource] {
        sources(state, sheet: TribeSheet(plots: plots), at: plot)
    }
}

extension TribeBook {
    /// 照清單上那一列蓋。
    @discardableResult
    func start(
        _ offer: TribeOffer,
        at plot: Int,
        state: AppState,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        build(offer.item, at: plot, state: state, now: now)
    }
}
