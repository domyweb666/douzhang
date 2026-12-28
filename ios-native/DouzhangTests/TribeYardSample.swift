@testable import Douzhang
import Foundation

/// 測試用的一塊部落：紀錄加地塊，三個動作照 TribeLand 走，成功才換掉地塊。
/// tree 是樹上點過的；第 2 棟起要先學會（learn）才動得了工。
struct TribeYardSample {
    var state: AppState
    var plots: [Int: TribePlot] = [:]
    var tree = TreeLog()

    init(_ amounts: [String: Int]) {
        state = TribeSample.have(amounts)
    }

    var shot: TribeSnapshot {
        TribeSample.shot(state, plots: plots, tree: tree)
    }

    func balance(_ typeId: String) -> Int? {
        shot.stocks.first { $0.id == typeId }?.balance
    }

    func built(_ plot: Int) -> TribeBuilt? {
        TribeSample.built(shot.plots[plot])
    }

    mutating func start(_ typeId: String, tier: Int, at plot: Int) -> Result<TribeDone, TribeFail> {
        let offer = TribeSample.offer(typeId, tier: tier)
        let now = TribeSample.now
        return keep(TribeLand.build(offer.item, at: plot, plots: plots, snapshot: shot, now: now))
    }

    mutating func give(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.give(at: plot, plots: plots, snapshot: shot, now: TribeSample.now))
    }

    mutating func clear(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.clear(at: plot, plots: plots, snapshot: shot))
    }

    /// 以前學過這條線第幾棟的蓋法：直接寫進紀錄，那一排就開著。
    mutating func learn(_ typeId: String, tier: Int) {
        let key = TreeSample.key(typeId, .learn, tier - 1)
        tree.nodes[key.text] = TreeSample.log([key], time: TribeSample.now).nodes[key.text]
    }

    private mutating func keep(
        _ result: Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>
    ) -> Result<TribeDone, TribeFail> {
        switch result {
        case let .success(moved):
            plots = moved.plots
            return .success(moved.done)
        case let .failure(fail):
            return .failure(fail)
        }
    }
}
