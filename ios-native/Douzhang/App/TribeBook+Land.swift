import Foundation

/// 地上的三個動作：動工、送物資、拆。
/// 每個都先自己用 state 與現在的地塊、樹算一次（TribeBook.shot）驗過才動，成功就存檔。
extension TribeBook {
    /// 在空地上蓋一樣，一次付清。成功就存檔。
    @discardableResult
    func build(
        _ item: GroveItem,
        at plot: Int,
        state: AppState,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, now: now)
        let result = TribeLand.build(item, at: plot, plots: plots, snapshot: snapshot, now: now)
        return keep(result, now: now)
    }

    /// 送物資到工地。
    @discardableResult
    func give(
        at plot: Int,
        state: AppState,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, now: now)
        return keep(TribeLand.give(at: plot, plots: plots, snapshot: snapshot, now: now), now: now)
    }

    /// 拆掉蓋好的、放棄在蓋的。三十樣蓋好了不能拆（.rooted），只能搬。
    @discardableResult
    func clear(
        at plot: Int,
        state: AppState,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, now: now)
        return keep(TribeLand.clear(at: plot, plots: plots, snapshot: snapshot), now: now)
    }
}
