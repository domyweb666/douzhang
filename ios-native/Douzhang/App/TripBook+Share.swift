import Foundation

/// 出門紀錄從外面進來的兩條路（iCloud 上別台的、匯入檔帶的），與用物資換東西。
extension TripBook {
    // MARK: 用物資

    /// 據點、招待、乾糧。現在不能買、不夠付、畫面拿著舊的都回 nil，什麼都不動。
    @discardableResult
    func buy(
        _ want: TripWant,
        shot: TripSnapshot,
        stocks: [TribeStock],
        now: Millis
    ) -> TripBuy? {
        // 連點兩下時第二下拿的是買之前算的餘額，會超花
        guard shot.spent == TripLedger(sheet.buys, seed: shot.map.seed).spent,
              let quote = TripShop.quote(want, shot), sheet.buys[quote.key.text] == nil,
              let parts = TribePurse.pay(quote.cost, from: stocks) else { return nil }
        var next = sheet
        next.buys[quote.key.text] = TripBuy(parts: parts, time: now, spot: quote.spot)
        next = TripJoin.settled(next)
        // 整理時被丟掉（筆數滿了、時刻壞掉）就當沒買
        guard let bought = next.buys[quote.key.text] else { return nil }
        adopt(next)
        return bought
    }

    // MARK: 同步、匯入

    /// 別台的合進來。有變才換、才存。
    func take(_ remotes: [TripSheet]) {
        guard !remotes.isEmpty else { return }
        let merged = TripJoin.merged(sheet, remotes)
        guard merged != TripJoin.merged(sheet, []) else { return }
        adopt(merged)
    }

    /// 匯入檔帶的先拿著，等使用者按「換掉」。檔裡沒有、讀不懂是 nil：到時候現有的留著。
    func hold(_ sheet: TripSheet?) {
        held = sheet
    }

    /// 按了「換掉」：走跟同步同一條合併，不是整份換掉。番茄換掉之後，對不到番茄的紀錄自然不算。
    /// 每一筆照檔裡原本的時刻比，所以用不到 now；留著是跟 TribeBook 同一個叫法。
    func adoptHeld(now _: Millis) {
        guard let incoming = held else { return }
        held = nil
        take([incoming])
    }

    func dropHeld() {
        held = nil
    }
}
