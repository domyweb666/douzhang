import Foundation

/// 地上的三個動作：動工、送物資、拆。
/// 每個都先自己用 state 與現在的地塊、樹算一次（TribeBook.shot）驗過才動，成功就存檔。
extension TribeBook {
    /// 在空地上動工。成功就存檔。
    @discardableResult
    func start(
        _ offer: TribeOffer,
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        let result = TribeLand.start(offer, at: plot, plots: plots, snapshot: snapshot, now: now)
        return keep(result, now: now)
    }

    /// 送物資到工地。
    @discardableResult
    func give(
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        return keep(TribeLand.give(at: plot, plots: plots, snapshot: snapshot, now: now), now: now)
    }

    /// 拆掉蓋好的、放棄在蓋的。蓋好的大房子開出的東西點過了就不能拆（.rooted），只能搬。
    @discardableResult
    func clear(
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        return keep(TribeLand.clear(at: plot, plots: plots, snapshot: snapshot), now: now)
    }
}
