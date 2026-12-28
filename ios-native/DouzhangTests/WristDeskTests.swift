@testable import Douzhang
import XCTest

/// 錶送來的一件事，手機做不做：重複、過期、對不上、沒有完整版。
final class WristDeskTests: XCTestCase {
    private let base = Moment.local(2026, 12, 28, 9)
    private let minute = Moment.minute

    private func focusing() -> AppState {
        Machine.start(Store.blank(), now: base)
    }

    private func desk(_ state: AppState, now: Millis, full: FullStatus = .owned) -> WristDesk {
        WristDesk(state: state, now: now, full: full)
    }

    /// 錶在 at 那一刻看著 state 按下。
    private func wish(
        _ move: WristWish.Move,
        seeing state: AppState,
        at time: Millis,
        tagId: String? = nil
    ) -> WristWish {
        WristWish(
            id: "one",
            move: move,
            pressedAt: time,
            seen: WristPlan.mark(state, now: time),
            tagId: tagId
        )
    }

    func test對得上就做() {
        let blank = Store.blank()
        let tagId = blank.settings.typeId
        let start = wish(.start, seeing: blank, at: base, tagId: tagId)
        XCTAssertEqual(desk(blank, now: base + 200).verdict(start), .start(tagId: tagId))
        let rang = base + 25 * minute
        let keep = wish(.keep, seeing: focusing(), at: rang)
        XCTAssertEqual(desk(focusing(), now: rang + 200).verdict(keep), .keep)
        let resting = Machine.keep(focusing(), now: rang, text: "")
        let back = wish(.back, seeing: resting, at: rang + minute)
        XCTAssertEqual(desk(resting, now: rang + minute).verdict(back), .back)
    }

    func test同一下送兩次第二次什麼都不做() {
        let blank = Store.blank()
        let start = wish(.start, seeing: blank, at: base, tagId: blank.settings.typeId)
        var desk = desk(blank, now: base)
        desk.done = ["one"]
        XCTAssertEqual(desk.verdict(start), .nothing)
    }

    func test連按兩下開始不會重開一趟() {
        let blank = Store.blank()
        var second = wish(.start, seeing: blank, at: base + 300, tagId: blank.settings.typeId)
        second.id = "two"
        XCTAssertEqual(desk(focusing(), now: base + 400).verdict(second), .refuse(.changed))
    }

    func test晚到的不做時鐘差很多的也不做() {
        let blank = Store.blank()
        let start = wish(.start, seeing: blank, at: base, tagId: blank.settings.typeId)
        let limit = WristLimit.waitMs
        XCTAssertEqual(desk(blank, now: base + limit).verdict(start), .refuse(.late))
        XCTAssertEqual(desk(blank, now: base - limit).verdict(start), .refuse(.late))
        XCTAssertNotEqual(desk(blank, now: base + limit - 1).verdict(start), .refuse(.late))
    }

    /// 錶看到的是上一趟響了，手機上已經收下、開始下一趟而且也響了：不准收到新的那趟。
    func test不會收錯一趟() {
        let rang = base + 25 * minute
        let keep = wish(.keep, seeing: focusing(), at: rang + 55 * minute)
        let later = Machine.start(
            Machine.backFromRest(Machine.keep(focusing(), now: rang, text: "")),
            now: rang + 25 * minute
        )
        let now = rang + 55 * minute
        XCTAssertEqual(Machine.phaseOf(later, now: now), .bell)
        XCTAssertEqual(desk(later, now: now).verdict(keep), .refuse(.changed))
    }

    func test還沒響不准收下休息過了不准回來() {
        let keep = wish(.keep, seeing: focusing(), at: base + minute)
        XCTAssertEqual(desk(focusing(), now: base + minute).verdict(keep), .refuse(.changed))
        let rang = base + 25 * minute
        let resting = Machine.keep(focusing(), now: rang, text: "")
        let back = wish(.back, seeing: resting, at: rang + 4 * minute)
        let over = Machine.backFromRest(resting)
        XCTAssertEqual(desk(over, now: rang + 4 * minute).verdict(back), .refuse(.changed))
    }

    func test手機上刪掉的標籤不准開() {
        let blank = Store.blank()
        let gone = wish(.start, seeing: blank, at: base, tagId: "gone-tag")
        XCTAssertEqual(desk(blank, now: base).verdict(gone), .refuse(.changed))
        let none = wish(.start, seeing: blank, at: base)
        XCTAssertEqual(desk(blank, now: base).verdict(none), .refuse(.changed))
    }

    func test沒有完整版只准看不准做() {
        let blank = Store.blank()
        let start = wish(.start, seeing: blank, at: base, tagId: blank.settings.typeId)
        let look = wish(.look, seeing: blank, at: base)
        XCTAssertEqual(desk(blank, now: base, full: .notOwned).verdict(start), .refuse(.noFull))
        XCTAssertEqual(desk(blank, now: base, full: .notOwned).verdict(look), .nothing)
        XCTAssertEqual(desk(blank, now: base, full: .unknown).verdict(start), .refuse(.checking))
        XCTAssertEqual(desk(blank, now: base, full: .unknown).verdict(look), .refuse(.checking))
    }

    func test存檔讀不懂時不接() {
        let blank = Store.blank()
        var desk = desk(blank, now: base)
        desk.isUnreadable = true
        let start = wish(.start, seeing: blank, at: base, tagId: blank.settings.typeId)
        XCTAssertEqual(desk.verdict(start), .refuse(.trouble))
        XCTAssertEqual(desk.verdict(wish(.look, seeing: blank, at: base)), .nothing)
    }

    // MARK: 裝進去、拆出來

    func test傳過去拆開還是一樣() {
        let sent = wish(.start, seeing: focusing(), at: base + 0.123, tagId: "work")
        let parcel = WristWire.pack(sent, as: WristWire.wish)
        XCTAssertEqual(WristWire.open(WristWish.self, from: parcel, key: WristWire.wish), sent)
        XCTAssertNil(WristWire.open(WristWish.self, from: parcel, key: WristWire.note))
    }

    func test看不懂的動作不當成別的() {
        let odd = Data(#"{"id":"x","move":"void","pressedAt":1,"seen":""}"#.utf8)
        let parcel = [WristWire.wish: odd]
        XCTAssertNil(WristWire.open(WristWish.self, from: parcel, key: WristWire.wish))
    }
}
