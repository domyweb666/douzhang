@testable import Douzhang
import XCTest

/// 要寫哪一趟、寫什麼。
final class CalendarRuleTests: XCTestCase {
    private let base = Moment.local(2026, 11, 1, 23, 50)

    private func running(doing: String = "") throws -> (AppState, FocusRun) {
        var state = Store.blank()
        state.doing = doing
        let next = Machine.start(state, now: base, zone: "Asia/Taipei")
        return try (next, XCTUnwrap(next.focusRun))
    }

    func test標題用在做什麼起訖照實跨午夜也一樣() throws {
        let (state, run) = try running(doing: "寫第三章")
        // 響了半小時才回來收：結束還是到點那一刻
        let kept = Machine.keep(state, now: run.endAt + 30 * Moment.minute, text: "")
        let entry = try XCTUnwrap(CalendarRule.entry(run, in: kept))
        XCTAssertEqual(entry.title, "寫第三章")
        XCTAssertEqual(entry.start, base)
        XCTAssertEqual(entry.end, run.endAt)
        XCTAssertEqual(entry.id, run.id)
        XCTAssertEqual(entry.zone, "Asia/Taipei")
    }

    func test沒寫在做什麼用標籤名() throws {
        let (state, run) = try running()
        let kept = Machine.keep(state, now: run.endAt, text: "")
        let entry = try XCTUnwrap(CalendarRule.entry(run, in: kept))
        XCTAssertEqual(entry.title, Machine.typeOf(state, run.typeId).name)
    }

    func test作廢與還沒收下的不寫() throws {
        let (state, run) = try running()
        XCTAssertNil(CalendarRule.entry(run, in: state))
        let gone = Machine.voidBean(state, now: base + 9 * Moment.minute, early: false)
        XCTAssertNil(CalendarRule.entry(run, in: gone))
    }

    func test開著買了沒寫過才寫() {
        func move(_ isOn: Bool, _ status: FullStatus, _ written: [String] = []) -> CalendarMove {
            CalendarRule.move("r1", isOn: isOn, status: status, written: written)
        }
        XCTAssertEqual(move(true, .owned), .write)
        XCTAssertEqual(move(true, .owned, ["r2"]), .write)
        XCTAssertEqual(move(true, .owned, ["r1"]), .skip)
        XCTAssertEqual(move(true, .unknown), .hold)
        XCTAssertEqual(move(true, .notOwned), .skip)
        for status in [FullStatus.unknown, .owned, .notOwned] {
            XCTAssertEqual(move(false, status), .skip)
        }
    }
}
