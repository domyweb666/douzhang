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
        return keep(TribeLand.start(offer, at: plot, plots: plots, snapshot: shot, now: now))
    }

    mutating func give(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.give(at: plot, plots: plots, snapshot: shot, now: TribeSample.now))
    }

    mutating func clear(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.clear(at: plot, plots: plots, snapshot: shot))
    }

    /// 到樹上學會這條線的第幾棟：真的走 Tree.light，要上一棟蓋好、付得起，物資照扣。
    mutating func learn(_ typeId: String, tier: Int) -> Result<TreeDone, TribeFail> {
        let key = TreeKey.node(TreeNode(typeId: typeId, branch: .learn, row: tier - 1))
        switch Tree.light(key, tree: tree, snapshot: shot, now: TribeSample.now) {
        case let .success(moved):
            tree = moved.tree
            return .success(moved.done)
        case let .failure(fail):
            return .failure(fail)
        }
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
