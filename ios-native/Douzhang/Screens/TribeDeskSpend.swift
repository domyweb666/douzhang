import Foundation

/// 花物資之前與之後的重算。餘額要用最新的一份，拿著舊的會超花。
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
}
