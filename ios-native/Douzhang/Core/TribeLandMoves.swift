import Foundation

/// 地塊的三個動作：蓋一樣、送物資到以前的工地、拆掉（不蓋了）。純函式，回新的整份地塊與結果，不存檔。
/// 第四個動作搬家在 TreeMoves.swift。
/// snapshot 要是用同一份 plots 剛算的：能不能做、餘額多少都照它，不信畫面傳進來的數字。
extension TribeLand {
    /// 在空地上蓋一樣：每一種物資都夠才蓋得成，一次付清，沒有蓋到一半。
    static func build(
        _ item: GroveItem,
        at plot: Int,
        plots: [Int: TribePlot],
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail> {
        guard snapshot.hasFire else { return .failure(.noFire) }
        guard let spot = state(at: plot, in: snapshot) else { return .failure(.outOfRange) }
        switch spot {
        case let .locked(era): return .failure(.locked(era))
        case .site, .done: return .failure(.taken)
        case .empty: break
        }
        guard plots[plot] == nil else { return .failure(.taken) }
        // 價錢與餘額照現在清單裡那一列：沒開的、蓋好的、有工地的不在裡面
        guard let listed = snapshot.offers.first(where: { $0.item == item }) else {
            return .failure(.notOffered)
        }
        guard listed.lack.isEmpty else {
            return .failure(.short(need: listed.lack.values.reduce(0, +)))
        }
        return .success(started(listed, at: plot, plots: plots, now: now))
    }

    /// 送物資到工地：一次送到滿或送光。
    static func give(
        at plot: Int,
        plots: [Int: TribePlot],
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail> {
        guard let spot = state(at: plot, in: snapshot) else { return .failure(.outOfRange) }
        guard let old = plots[plot] else { return .failure(.nothingHere) }
        switch spot {
        case .locked, .empty:
            return .failure(.nothingHere)
        case .done:
            return .failure(.alreadyDone)
        case let .site(built):
            guard built.canGive > 0 else { return .failure(.nothingToGive) }
            return .success(given(built, old: old, at: plot, plots: plots, now: now))
        }
    }

    /// 拆掉蓋好的、放棄在蓋的：同一個動作，投進去的全部退回。
    static func clear(
        at plot: Int,
        plots: [Int: TribePlot],
        snapshot: TribeSnapshot
    ) -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail> {
        guard let spot = state(at: plot, in: snapshot) else { return .failure(.outOfRange) }
        guard plots[plot] != nil else { return .failure(.nothingHere) }
        switch spot {
        case .locked, .empty:
            return .failure(.nothingHere)
        case let .site(built), let .done(built):
            // 三十樣拆了拿回物資，它給過的要倒扣，效果也會不見：只能搬
            guard !built.isRooted else { return .failure(.rooted) }
            var next = plots
            next[plot] = nil
            let done = TribeDone(
                deed: .cleared,
                plot: plot,
                built: built,
                moved: built.paid,
                finished: false
            )
            return .success((plots: next, done: done))
        }
    }

    // MARK: 細節

    /// 第幾塊地現在怎樣；index 不在範圍內回 nil。
    static func state(at plot: Int, in snapshot: TribeSnapshot) -> TribePlotState? {
        let isInside = (0 ..< TribeRule.plotCount).contains(plot)
        guard isInside, snapshot.plots.indices.contains(plot) else { return nil }
        return snapshot.plots[plot]
    }

    private static func started(
        _ offer: TribeOffer,
        at plot: Int,
        plots: [Int: TribePlot],
        now: Millis
    ) -> (plots: [Int: TribePlot], done: TribeDone) {
        let parts = offer.need.reduce(into: [String: Int]()) { $0[$1.key.rawValue] = $1.value }
        let paid = offer.need.values.reduce(0, +)
        var next = plots
        next[plot] = TribePlot(
            typeId: offer.typeId,
            tier: offer.tier,
            paid: paid,
            startedAt: now,
            doneAt: now,
            parts: parts,
            item: offer.item.text
        )
        let built = TribeBuilt(
            typeId: offer.typeId,
            god: offer.god,
            goods: offer.goods,
            tagName: offer.tagName,
            color: offer.color,
            tier: offer.tier,
            paid: paid,
            cost: paid,
            canGive: 0,
            isRooted: offer.tier > 0,
            parts: offer.need
        )
        let done = TribeDone(
            deed: .started,
            plot: plot,
            built: built,
            moved: paid,
            finished: true
        )
        return (plots: next, done: done)
    }

    private static func given(
        _ built: TribeBuilt,
        old: TribePlot,
        at plot: Int,
        plots: [Int: TribePlot],
        now: Millis
    ) -> (plots: [Int: TribePlot], done: TribeDone) {
        let moved = built.canGive
        var after = built
        after.paid = built.paid + moved
        // 沒付滿就是餘額送光了
        after.canGive = 0
        after.parts = [built.goods: after.paid]
        let finished = after.isDone
        var kept = old
        kept.paid = after.paid
        kept.doneAt = finished ? now : nil
        var next = plots
        next[plot] = kept
        after.isRooted = finished && GroveItem(plot: kept) != nil
        let done = TribeDone(
            deed: .gave,
            plot: plot,
            built: after,
            moved: moved,
            finished: finished
        )
        return (plots: next, done: done)
    }
}
