import Foundation

/// 樹上的兩個動作：點亮一顆、換物資。純函式，回新的整份 TreeLog 與結果，不存檔。
/// snapshot 要是用同一份地塊與 tree 剛算的：能不能點、餘額多少都照它，不信畫面傳進來的數字。
/// 點了不退、不能忘掉，所以沒有反過來的動作。
extension Tree {
    static func light(
        _ key: TreeKey,
        tree: TreeLog,
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(tree: TreeLog, done: TreeDone), TribeFail> {
        guard tree.nodes[key.text] == nil else { return .failure(.alreadyDone) }
        guard tree.nodes.count < TreeRule.nodesMax else { return .failure(.full) }
        return price(key, in: snapshot.tree).map { parts in
            var next = tree
            next.nodes[key.text] = TreeBuy(parts: parts, time: now.rounded(.down))
            return (tree: next, done: TreeDone(key: key, paid: parts))
        }
    }

    /// 現在點這一顆誰付幾份；還不能點、付不起回原因。
    private static func price(
        _ key: TreeKey,
        in shot: TreeShot
    ) -> Result<[String: Int], TribeFail> {
        switch key {
        case let .node(node):
            guard let cell = shot.cell(node) else { return .failure(.notOffered) }
            if let fail = block(cell.state, need: cell.need) {
                return .failure(fail)
            }
            return .success(cell.cost > 0 ? [node.typeId: cell.cost] : [:])
        case let .join(kind):
            guard let cell = shot.joins.first(where: { $0.kind == kind }) else {
                return .failure(.notOffered)
            }
            // 一邊不夠就兩邊都不扣
            if let fail = block(cell.state, need: cell.need.values.reduce(0, +)) {
                return .failure(fail)
            }
            return .success(cell.parts)
        }
    }

    /// 這個狀態為什麼不能點；可以點回 nil。
    private static func block(_ state: TreeState, need: Int) -> TribeFail? {
        switch state {
        case .locked: .notOpen
        case .learned, .site, .built, .done: .alreadyDone
        case .open: need > 0 ? .short(need: need) : nil
        }
    }

    /// 換物資：from 那種給 got × 幾份，into 那種拿 got 份。要先學會以物易物。
    /// 每換一次記一筆，鍵是那一刻的整毫秒，撞到就往後挪 1。
    static func swap(
        _ ask: TreeSwapAsk,
        tree: TreeLog,
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(tree: TreeLog, done: TreeDone), TribeFail> {
        guard let rate = snapshot.tree.swapRate, rate == TreeRule.swapRate,
              let node = TreeEffects(tree).swapNode else { return .failure(.notOpen) }
        guard ask.from != ask.into, TreeRule.swapGot.contains(ask.got),
              snapshot.stocks.contains(where: { $0.id == ask.into }),
              let giver = snapshot.stocks.first(where: { $0.id == ask.from }),
              let first = TreeRule.stamp(now) else { return .failure(.notOffered) }
        guard tree.swaps.count < TreeRule.swapsMax else { return .failure(.full) }
        let gave = ask.got * rate
        guard giver.balance >= gave else { return .failure(.short(need: gave - giver.balance)) }
        var stamp = first
        while tree.swaps[String(stamp)] != nil {
            stamp += 1
        }
        var next = tree
        let swap = TreeSwap(from: ask.from, into: ask.into, gave: gave, got: ask.got)
        next.swaps[String(stamp)] = swap
        return .success((tree: next, done: TreeDone(key: .node(node), paid: [ask.from: gave])))
    }
}

/// 要換什麼：from 那種給、into 那種拿 got 份。
struct TreeSwapAsk: Equatable {
    var from: String
    var into: String
    var got: Int
}

extension TreeShot {
    /// 樹上的那一格；標籤不在（刪掉了）、排數不對回 nil。
    func cell(_ node: TreeNode) -> TreeCell? {
        guard let line = lines.first(where: { $0.stock.id == node.typeId }) else { return nil }
        let cells = line.cells(node.branch)
        return cells.indices.contains(node.row) ? cells[node.row] : nil
    }
}

extension TreeLine {
    /// 那一欄的五格。
    func cells(_ branch: TreeBranch) -> [TreeCell] {
        switch branch {
        case .learn: trunk
        case .tech: tech
        case .rite: rite
        }
    }
}

/// 搬家：地上的東西原封不動換一塊空地，不花物資。蓋好的房子開出的東西點過之後不能拆，只能這樣挪。
extension TribeLand {
    static func move(
        from: Int,
        to target: Int,
        plots: [Int: TribePlot],
        snapshot: TribeSnapshot
    ) -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail> {
        guard let here = state(at: from, in: snapshot),
              let there = state(at: target, in: snapshot) else { return .failure(.outOfRange) }
        guard let plot = plots[from] else { return .failure(.nothingHere) }
        let built: TribeBuilt
        switch here {
        case .locked, .empty: return .failure(.nothingHere)
        case let .site(found), let .done(found): built = found
        }
        switch there {
        case let .locked(era): return .failure(.locked(era))
        case .site, .done: return .failure(.taken)
        case .empty: break
        }
        guard plots[target] == nil else { return .failure(.taken) }
        var next = plots
        next[from] = nil
        next[target] = plot
        let done = TribeDone(deed: .moved, plot: target, built: built, moved: 0, finished: false)
        return .success((plots: next, done: done))
    }
}
