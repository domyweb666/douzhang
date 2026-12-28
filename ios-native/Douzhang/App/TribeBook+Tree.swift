import Foundation

/// 科技樹的動作：點亮一顆、換物資、把房子搬到別塊地。
/// 跟動工、送、拆一樣：先自己用 state 與現在的地塊、樹算一次（TribeBook.shot）驗過才動，成功就存檔。
extension TribeBook {
    /// 點亮樹上的一顆（學蓋法、技術、祭典、合）。點了不退。
    @discardableResult
    func light(_ key: TreeKey, state: AppState, now: Millis) -> Result<TreeDone, TribeFail> {
        let snapshot = shot(state, now: now)
        return kept(Tree.light(key, tree: tree, snapshot: snapshot, now: now))
    }

    /// 換物資：from 那種給 got × 2 份，target 那種拿 got 份。要先學會以物易物。
    @discardableResult
    func swap(
        from: String,
        to target: String,
        got: Int,
        state: AppState,
        now: Millis
    ) -> Result<TreeDone, TribeFail> {
        let ask = TreeSwapAsk(from: from, into: target, got: got)
        let snapshot = shot(state, now: now)
        return kept(Tree.swap(ask, tree: tree, snapshot: snapshot, now: now))
    }

    /// 把地上的東西搬到另一塊空地，不花物資。兩塊地都蓋上時刻：別台才知道原本那塊空了。
    @discardableResult
    func move(
        from: Int,
        to target: Int,
        state: AppState,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, now: now)
        let result = TribeLand.move(from: from, to: target, plots: plots, snapshot: snapshot)
        return keep(result, also: [from], now: now)
    }

    /// 成功才換掉樹的狀態並存檔；失敗什麼都不動。
    private func kept(
        _ result: Result<(tree: TreeLog, done: TreeDone), TribeFail>
    ) -> Result<TreeDone, TribeFail> {
        result.map { moved in
            keep(tree: moved.tree)
            return moved.done
        }
    }
}
