@testable import Douzhang
import Foundation

/// 科技樹測試共用的假資料。五個預設標籤之外，c1、c2 是自訂標籤（無名之神的線）。
enum TreeSample {
    static let custom = "c1"
    static let other = "c2"
    static let presets = ["t1", "t2", "t3", "t4", "t5"]
    /// 點亮的時刻：比測試裡排的每一趟都晚，才不會順便算出技術多給的物資
    static let late = Moment.local(2029, 1, 1, 12)

    /// 每個標籤累計剛好這麼多份；customs 是加進設定的自訂標籤，照順序排在預設的後面。
    static func state(_ amounts: [String: Int], customs: [String] = [custom]) -> AppState {
        var state = TribeSample.have(amounts)
        for typeId in customs {
            let tag = TagType(id: typeId, name: "自訂" + typeId, len: 25, color: .red)
            state.settings.types.append(tag)
        }
        return state
    }

    static func node(_ typeId: String, _ branch: TreeBranch, _ row: Int) -> TreeNode {
        TreeNode(typeId: typeId, branch: branch, row: row)
    }

    static func key(_ typeId: String, _ branch: TreeBranch, _ row: Int) -> TreeKey {
        .node(node(typeId, branch, row))
    }

    /// 點過這幾顆的紀錄：每一顆照原價、由自己那條線付。「合」付的要另外排。
    static func log(_ keys: [TreeKey], time: Millis = late) -> TreeLog {
        var log = TreeLog()
        for key in keys {
            var parts: [String: Int] = [:]
            if case let .node(node) = key, let cost = TreeRule.cost(node), cost > 0 {
                parts[node.typeId] = cost
            }
            log.nodes[key.text] = TreeBuy(parts: parts, time: time)
        }
        return log
    }

    /// 把一個標籤從設定裡刪掉（留在刪掉的那一份裡，跟使用者在設定頁刪的一樣）。
    static func remove(_ typeId: String, from state: inout AppState) {
        guard let index = state.settings.types.firstIndex(where: { $0.id == typeId }) else {
            return
        }
        let gone = state.settings.types.remove(at: index)
        state.settings.removedTypes.append(RemovedTag(type: gone, removedAt: TribeSample.now))
    }
}

/// 測試用的一塊部落加一棵樹：動作照 TribeLand 與 Tree 走，成功才換掉地塊或樹。
struct TreeYardSample {
    var state: AppState
    var plots: [Int: TribePlot] = [:]
    var tree = TreeLog()
    /// 動作發生的那一刻
    var now = TreeSample.late

    init(_ amounts: [String: Int], customs: [String] = [TreeSample.custom]) {
        state = TreeSample.state(amounts, customs: customs)
    }

    var shot: TribeSnapshot {
        Tribe.snapshot(state, plots: plots, tree: tree, now: now)
    }

    func balance(_ typeId: String) -> Int? {
        shot.stocks.first { $0.id == typeId }?.balance
    }

    func cell(_ typeId: String, _ branch: TreeBranch, _ row: Int) -> TreeCell? {
        shot.tree.cell(TreeSample.node(typeId, branch, row))
    }

    func join(_ kind: TreeJoinKind) -> TreeJoinCell? {
        shot.tree.joins.first { $0.kind == kind }
    }

    func built(_ plot: Int) -> TribeBuilt? {
        TribeSample.built(shot.plots[plot])
    }

    /// 直接在地上放蓋好的第 1 到第 count 棟（原價付滿），從第一塊空地排起。
    mutating func raise(_ typeId: String, count: Int) {
        for tier in 1 ... max(1, count) {
            let spot = (0 ..< TribeRule.plotCount).first { plots[$0] == nil } ?? 0
            plots[spot] = TribeSample.plot(typeId, tier: tier)
        }
    }

    /// 以前點過、或別台舊版點的：app 裡已經沒有點亮這個動作，直接寫進紀錄
    mutating func light(_ key: TreeKey) {
        tree.nodes[key.text] = TreeSample.log([key], time: now).nodes[key.text]
    }

    mutating func light(
        _ typeId: String,
        _ branch: TreeBranch,
        _ row: Int
    ) {
        light(TreeSample.key(typeId, branch, row))
    }

    mutating func swap(from: String, into: String, got: Int) -> Result<TreeDone, TribeFail> {
        let ask = TreeSwapAsk(from: from, into: into, got: got)
        return keep(Tree.swap(ask, tree: tree, snapshot: shot, now: now))
    }

    mutating func start(_ typeId: String, tier: Int, at plot: Int) -> Result<TribeDone, TribeFail> {
        let item = GroveItem(god: TribeRule.god(typeId), tier: tier)
        return keep(TribeLand.build(item, at: plot, plots: plots, snapshot: shot, now: now))
    }

    mutating func give(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.give(at: plot, plots: plots, snapshot: shot, now: now))
    }

    mutating func clear(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.clear(at: plot, plots: plots, snapshot: shot))
    }

    mutating func move(from: Int, to target: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.move(from: from, to: target, plots: plots, snapshot: shot))
    }

    private mutating func keep(
        _ result: Result<(tree: TreeLog, done: TreeDone), TribeFail>
    ) -> Result<TreeDone, TribeFail> {
        switch result {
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

extension TreeAnswer {
    /// 照答案檔排出那一局：地塊照編號 0 起放，節點與換物資都記在比每一趟晚的時刻。
    var yard: TreeYardSample {
        var yard = TreeYardSample(earned)
        for (index, item) in plots.enumerated() {
            yard.plots[index] = TribePlot(
                typeId: item.typeId,
                tier: item.tier,
                paid: item.paid,
                startedAt: TribeSample.now,
                doneAt: item.paid >= item.cost ? TribeSample.now : nil,
                // 跟原價一樣的不記，跟動工時寫的一樣
                cost: item.cost == TribeRule.cost(tier: item.tier) ? nil : item.cost
            )
        }
        for (text, parts) in nodes {
            yard.tree.nodes[text] = TreeBuy(parts: parts, time: TreeSample.late)
        }
        for (offset, swap) in swaps.enumerated() {
            yard.tree.swaps[String(offset + 1)] = TreeSwap(
                from: swap.from,
                into: swap.into,
                gave: swap.got * TreeRule.swapRate,
                got: swap.got
            )
        }
        return yard
    }
}
