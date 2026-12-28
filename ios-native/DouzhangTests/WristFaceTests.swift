@testable import Douzhang
import XCTest

/// 錶上這一刻該畫什麼：照手機最後傳來的那一份與現在幾點算，手機不在旁邊也走得對。
final class WristFaceTests: XCTestCase {
    private let base = Moment.local(2026, 12, 28, 9)
    private let minute = Moment.minute

    private func card(_ state: AppState) -> WristCard {
        WristPlan.card(
            state, hasFull: true, tint: { _ in 7 }, lenText: { "\(Int($0.len))" }
        )
    }

    private func focusing() -> AppState {
        Machine.start(Store.blank(), now: base)
    }

    func test沒收到過與沒買完整版各是一頁() {
        XCTAssertEqual(WristFace.now(nil, at: base), .empty)
        XCTAssertEqual(WristFace.now(.locked, at: base), .locked)
        let locked = WristPlan.card(
            focusing(),
            hasFull: false,
            tint: { _ in 0 },
            lenText: { _ in "" }
        )
        XCTAssertEqual(locked, .locked)
    }

    func test計時走到結束時刻就是響了() throws {
        let card = card(focusing())
        let span = try XCTUnwrap(card.span)
        let end = try XCTUnwrap(span.endAt)
        XCTAssertEqual(WristFace.now(card, at: end - 1), .focus(span))
        XCTAssertEqual(WristFace.now(card, at: end), .bell(span))
        XCTAssertEqual(WristFace.focus(span).mark, WristFace.bell(span).mark)
    }

    func test休息到點回待機我自己決定的不會自己結束() {
        var state = focusing()
        let done = base + 25 * minute
        let auto = card(Machine.keep(state, now: done, text: ""))
        XCTAssertNotNil(WristFace.now(auto, at: done).counting)
        XCTAssertEqual(WristFace.now(auto, at: done + 60 * minute), .idle)
        state.settings.restMode = .own
        let own = card(Machine.keep(state, now: done, text: ""))
        let face = WristFace.now(own, at: done + 600 * minute)
        XCTAssertEqual(face, .rest(WristSpan(startAt: done, endAt: nil)))
        XCTAssertNil(face.counting)
    }

    /// 手機在背景睡著時，下一趟在錶上照樣接得下去，而且記號跟手機醒來算的一樣。
    func test休息完自動開始的那一趟錶與手機算的一樣() throws {
        var state = focusing()
        state.settings.autoNext = true
        let resting = Machine.keep(state, now: base + 25 * minute, text: "")
        let sent = card(resting)
        let next = try XCTUnwrap(sent.next)
        let end = try XCTUnwrap(next.endAt)
        XCTAssertEqual(WristFace.now(sent, at: next.startAt - 1), .idle)
        XCTAssertEqual(WristFace.now(sent, at: next.startAt), .focus(next))
        XCTAssertEqual(WristFace.now(sent, at: end), .bell(next))
        let woke = Machine.settle(resting, now: end + minute)
        XCTAssertEqual(WristPlan.mark(woke, now: end + minute), WristFace.bell(next).mark)
    }

    func test再做一下就是新的記號() {
        let rang = base + 25 * minute
        let more = Machine.flow(focusing(), now: rang, minutes: 15)
        XCTAssertNotEqual(
            WristPlan.mark(focusing(), now: rang), WristPlan.mark(more, now: rang)
        )
    }

    func test存檔讀回來記號還是一樣() throws {
        let state = Machine.start(Store.blank(), now: base + 123.456)
        let loaded = try StateDecoding.parse(StateEncoding.text(state))
        XCTAssertEqual(WristPlan.mark(loaded, now: base), WristPlan.mark(state, now: base))
    }

    func test標籤清單照手機的順序與選著的那個() {
        let state = Store.blank()
        let card = card(state)
        XCTAssertEqual(card.tags.map(\.id), state.settings.types.map(\.id))
        XCTAssertEqual(card.tag?.id, state.settings.typeId)
        XCTAssertEqual(card.tag?.tint, 7)
    }

    // MARK: 字

    func test倒數的字跟手機同一種進位() {
        for left in [0.0, 1, 999, 1000, 59001, 60000, 1_499_999, 7_200_000, -5] {
            XCTAssertEqual(WristText.clock(left), TimeText.mmss(left))
        }
        XCTAssertEqual(WristText.minutes(61000), 2)
        XCTAssertEqual(WristText.minutes(60000), 1)
        XCTAssertEqual(WristText.minutes(1), 1)
    }

    func test進度在零到一之間() {
        let span = WristSpan(startAt: base, endAt: base + 10 * minute)
        XCTAssertEqual(WristText.part(span, at: base - minute), 0)
        XCTAssertEqual(WristText.part(span, at: base + 5 * minute), 0.5)
        XCTAssertEqual(WristText.part(span, at: base + 20 * minute), 1)
        XCTAssertEqual(WristText.part(WristSpan(startAt: base, endAt: nil), at: base), 0)
    }

    func test跟手機同一個詞的字一樣() {
        XCTAssertEqual(WristWords.start, Words.start)
        XCTAssertEqual(WristWords.back, Words.backFromRestButton)
        XCTAssertEqual(WristWords.focusing, Words.liveFocusing)
        XCTAssertEqual(WristWords.ripe, Words.liveRipe)
        XCTAssertEqual(WristWords.resting, Words.liveResting)
    }

    // MARK: 新舊與震動

    func test晚到的舊狀態不蓋掉新的() {
        let old = WristNote(card: .locked, madeAt: base)
        let new = WristNote(card: card(focusing()), madeAt: base + 5)
        XCTAssertEqual(WristSync.newer(nil, old, now: base), old)
        XCTAssertEqual(WristSync.newer(new, old, now: base + 10), new)
        XCTAssertEqual(WristSync.newer(old, new, now: base + 10), new)
        // 手機的時鐘往回撥過：手上那份在未來，照新來的
        let ahead = WristNote(card: .locked, madeAt: base + 60 * minute)
        XCTAssertEqual(WristSync.newer(ahead, old, now: base), old)
    }

    func test一次到點只震一下() {
        let card = card(focusing())
        let end = base + 25 * minute
        var buzz = WristBuzz()
        XCTAssertFalse(buzz.take(card, at: end - 1))
        XCTAssertTrue(buzz.take(card, at: end))
        XCTAssertFalse(buzz.take(card, at: end + 100))
        XCTAssertFalse(buzz.hear(card, at: end + 200), "錶自己震過，轉過來的通知不再響")
        var late = WristBuzz()
        XCTAssertFalse(late.take(card, at: end + WristLimit.buzzMs), "很久才抬手看，不補震")
        XCTAssertTrue(late.hear(card, at: end + minute), "錶自己沒震過，通知要響")
        XCTAssertFalse(late.take(card, at: end + 1))
        XCTAssertTrue(late.hear(nil, at: end))
    }
}
