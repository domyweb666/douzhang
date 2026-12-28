import Foundation

/// 樹上的動作只剩換物資。純函式，回新的整份 TreeLog 與結果，不存檔。
/// 點亮在 2026-12-29 拿掉：以前付過的全退了，還能點就是白拿。別加回來。
/// snapshot 要是用同一份地塊與 tree 剛算的：餘額多少都照它，不信畫面傳進來的數字。
extension Tree {
    /// 換物資：from 那種給 got × 幾份，into 那種拿 got 份。市集蓋好（或以前學過以物易物）才能換。
    /// from、into 是物資的 rawValue。
    /// 每換一次記一筆，鍵是那一刻的整毫秒，撞到就往後挪 1。
    static func swap(
        _ ask: TreeSwapAsk,
        tree: TreeLog,
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(tree: TreeLog, done: TreeDone), TribeFail> {
        guard let rate = snapshot.tree.swapRate, rate == TreeRule.swapRate
        else { return .failure(.notOpen) }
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
        return .success((tree: next, done: TreeDone(paid: [ask.from: gave])))
    }
}

/// 要換什麼：from 那種給、into 那種拿 got 份。
struct TreeSwapAsk: Equatable {
    var from: String
    var into: String
    var got: Int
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
