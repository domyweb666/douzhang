import Foundation

/// 花物資的動作（動工、送、拆）與之前之後的重算。餘額要用最新的一份，拿著舊的會超花。
extension TribeDesk {
    /// 據點、招待、乾糧：扣掉、兩份一起重算、收半頁。買不成（畫面拿著舊的）只重算，回 nil。
    /// 拜、震、那句話不在這裡，由叫的人接著 rejoice。
    func buy(
        _ want: TripWant,
        state: AppState,
        book: TribeBook,
        trips: TripBook,
        now: Millis
    ) -> TripBuy? {
        catchUp(state, book: book, trips: trips, now: now)
        guard let shot = self.trips, let stocks = snapshot?.stocks else { return nil }
        let bought = trips.buy(want, shot: shot, stocks: stocks, now: now)
        refresh(state, book: book, trips: trips, now: now)
        if bought != nil {
            trip.panel = nil
        }
        return bought
    }

    /// 別台剛合進來的還沒重算過，就先算一次再動。
    func catchUp(_ state: AppState, book: TribeBook, trips: TripBook?, now: Millis) {
        guard let trips, !isCurrent(plots: book.plots, sheet: trips.sheet) else { return }
        refresh(state, book: book, trips: trips, now: now)
    }

    // trips 要給：動作之前先看別台剛合進來的算過沒，之後重算要用它算以前搬回來的物資。

    func start(
        _ offer: TribeOffer,
        state: AppState,
        book: TribeBook,
        trips: TripBook? = nil,
        now: Millis
    ) {
        guard let plot = picked else { return }
        let bench = TreeBench(desk: self, state: state, book: book, trips: trips)
        start(offer, at: plot, bench: bench, now: now)
    }

    /// 清單選的、選地模式點的都走這裡。紀錄、小本子、出門紀錄照樹頁的包法包成一份（TreeBench）。
    func start(_ offer: TribeOffer, at plot: Int, bench: TreeBench, now: Millis) {
        let state = bench.state
        let book = bench.book
        catchUp(state, book: book, trips: bench.trips, now: now)
        let result = book.start(offer, at: plot, state: state, trip: trip.shot, now: now)
        settle(result, state: state, book: book, trips: bench.trips, now: now)
    }

    func give(state: AppState, book: TribeBook, trips: TripBook? = nil, now: Millis) {
        guard let plot = picked else { return }
        catchUp(state, book: book, trips: trips, now: now)
        let result = book.give(at: plot, state: state, trip: trip.shot, now: now)
        settle(result, state: state, book: book, trips: trips, now: now)
    }

    /// 拆掉、不蓋了是同一個動作。
    func clear(state: AppState, book: TribeBook, trips: TripBook? = nil, now: Millis) {
        guard let plot = picked else { return }
        catchUp(state, book: book, trips: trips, now: now)
        let result = book.clear(at: plot, state: state, trip: trip.shot, now: now)
        settle(result, state: state, book: book, trips: trips, now: now)
    }
}
