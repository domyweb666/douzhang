import Foundation

/// 地塊的三個動作：動工、送物資、拆掉（不蓋了）。純函式，回新的整份地塊與結果，不存檔。
/// 第四個動作搬家在 TreeMoves.swift。
/// snapshot 要是用同一份 plots 剛算的：能不能做、餘額多少都照它，不信畫面傳進來的數字。
extension TribeLand {
    /// 在空地上動工。大房子有多少先送多少；小東西要一次付滿。
    static func start(
        _ offer: TribeOffer,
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
        // 傳進來的那一列可能是舊的：用現在清單裡同一列的價錢與餘額
        let match = snapshot.offers.first { $0.typeId == offer.typeId && $0.tier == offer.tier }
        // 還不會蓋的那一列只是給人看要先學哪一顆，不能動工
        guard let listed = match, listed.gate == nil else { return .failure(.notOffered) }
        if let need = shortfall(listed) {
            return .failure(.short(need: need))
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
            // 後面那一棟還在就拆前面的，順序會亂
            guard !built.laterFirst else { return .failure(.laterFirst) }
            // 它開出的東西點過了：拆了拿回物資、技術照用，等於白拿。只能搬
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

    /// 動工還差幾份；夠了回 nil。大房子只要有 1 份就能動工。
    private static func shortfall(_ offer: TribeOffer) -> Int? {
        if offer.tier == 0 {
            return offer.balance < offer.cost ? offer.cost - offer.balance : nil
        }
        return offer.balance > 0 ? nil : 1
    }

    private static func started(
        _ offer: TribeOffer,
        at plot: Int,
        plots: [Int: TribePlot],
        now: Millis
    ) -> (plots: [Int: TribePlot], done: TribeDone) {
        let paid = min(offer.balance, offer.cost)
        let finished = paid >= offer.cost
        var next = plots
        next[plot] = TribePlot(
            typeId: offer.typeId,
            tier: offer.tier,
            paid: paid,
            startedAt: now,
            doneAt: finished ? now : nil,
            // 動工這一刻的價錢記下來，之後再學到折扣這一棟也不變；跟原價一樣就不用記
            cost: offer.cost == TribeRule.cost(tier: offer.tier) ? nil : offer.cost
        )
        let built = TribeBuilt(
            typeId: offer.typeId,
            god: offer.god,
            goods: offer.goods,
            tagName: offer.tagName,
            color: offer.color,
            tier: offer.tier,
            paid: paid,
            cost: offer.cost,
            // 沒付滿就是餘額送光了
            canGive: 0,
            laterFirst: finished && hasLater(next, typeId: offer.typeId, tier: offer.tier),
            opens: opens(offer.typeId, tier: offer.tier)
        )
        let done = TribeDone(
            deed: .started,
            plot: plot,
            built: built,
            moved: paid,
            finished: finished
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
        let finished = after.isDone
        var kept = old
        kept.paid = after.paid
        kept.doneAt = finished ? now : nil
        var next = plots
        next[plot] = kept
        after.laterFirst = finished && hasLater(next, typeId: built.typeId, tier: built.tier)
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
