@testable import Douzhang
import XCTest

/// 假的系統行事曆：記寫了什麼，權限與寫不寫得成照測試擺的。
actor FakeCalendar: CalendarDoor {
    private var allowed: CalendarAccess
    private var fails = false
    private(set) var asked = 0
    private(set) var titles: [String] = []

    init(_ allowed: CalendarAccess = .granted) {
        self.allowed = allowed
    }

    func set(_ next: CalendarAccess, fails: Bool = false) {
        allowed = next
        self.fails = fails
    }

    func access() -> CalendarAccess {
        allowed
    }

    func ask() -> Bool {
        asked += 1
        return allowed == .granted
    }

    func write(_ entry: CalendarEntry) -> CalendarProblem? {
        guard allowed == .granted else { return .noAccess }
        guard !fails else { return .failed }
        titles.append(entry.title)
        return nil
    }
}

/// 寫進行事曆的開關：只寫打開之後的、不重複、沒權限、沒完整版。
@MainActor
final class CalendarLinkTests: XCTestCase {
    private let suite = "CalendarLinkTests"

    private func fresh() throws -> UserDefaults {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        for key in [CalendarLink.switchKey, CalendarLink.writtenKey] {
            defaults.removeObject(forKey: key)
        }
        return defaults
    }

    private func entry(_ id: String) -> CalendarEntry {
        CalendarEntry(id: id, title: id, start: 0, end: Moment.minute, zone: nil)
    }

    private func opened(_ door: FakeCalendar) async throws -> CalendarLink {
        let link = try CalendarLink(door: door, defaults: fresh())
        link.setStatus(.owned)
        await link.turn(true)
        return link
    }

    func test預設關著不問權限也不寫() async throws {
        let door = FakeCalendar()
        let link = try CalendarLink(door: door, defaults: fresh())
        link.setStatus(.owned)
        link.kept(entry("a"))
        await link.sending?.value
        XCTAssertFalse(link.isOn)
        let asked = await door.asked
        let titles = await door.titles
        XCTAssertEqual(asked, 0)
        XCTAssertEqual(titles, [])
    }

    func test打開之後收下的才寫而且不重複() async throws {
        let door = FakeCalendar()
        let link = try CalendarLink(door: door, defaults: fresh())
        link.setStatus(.owned)
        link.kept(entry("before"))
        await link.turn(true)
        link.kept(entry("a"))
        link.kept(entry("a"))
        link.kept(entry("b"))
        await link.sending?.value
        let titles = await door.titles
        XCTAssertEqual(titles, ["a", "b"])
        XCTAssertNil(link.problem)
    }

    func test重開之後還記得開著與寫過哪幾趟() async throws {
        let door = FakeCalendar()
        let link = try await opened(door)
        link.kept(entry("a"))
        await link.sending?.value
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let again = CalendarLink(door: door, defaults: defaults)
        again.setStatus(.owned)
        XCTAssertTrue(again.isOn)
        again.kept(entry("a"))
        await again.sending?.value
        let titles = await door.titles
        XCTAssertEqual(titles, ["a"])
    }

    func test不允許就不開講那一句() async throws {
        let link = try await opened(FakeCalendar(.denied))
        XCTAssertFalse(link.isOn)
        XCTAssertEqual(link.problem, .noAccess)
        let opensSettings = await link.needsSettings()
        XCTAssertTrue(opensSettings)
    }

    func test開著之後權限被關掉講一句打開了就收掉() async throws {
        let door = FakeCalendar()
        let link = try await opened(door)
        await door.set(.denied)
        link.kept(entry("a"))
        await link.sending?.value
        XCTAssertEqual(link.problem, .noAccess)
        XCTAssertTrue(link.isOn)
        await door.set(.granted)
        await link.look()
        XCTAssertNil(link.problem)
    }

    func test換機還原沒問過權限點那一句直接問() async throws {
        let door = FakeCalendar()
        let link = try await opened(door)
        await door.set(.undetermined)
        await link.look()
        XCTAssertEqual(link.problem, .noAccess)
        let opensSettings = await link.needsSettings()
        XCTAssertFalse(opensSettings)
        let asked = await door.asked
        XCTAssertEqual(asked, 2)
    }

    func test沒寫成不算寫過下一趟寫成就不講了() async throws {
        let door = FakeCalendar()
        let link = try await opened(door)
        await door.set(.granted, fails: true)
        link.kept(entry("a"))
        await link.sending?.value
        XCTAssertEqual(link.problem, .failed)
        await door.set(.granted)
        link.kept(entry("a"))
        await link.sending?.value
        XCTAssertNil(link.problem)
        let titles = await door.titles
        XCTAssertEqual(titles, ["a"])
    }

    func test沒買打不開退款就停開關留著() async throws {
        let door = FakeCalendar()
        let shut = try CalendarLink(door: door, defaults: fresh())
        shut.setStatus(.notOwned)
        await shut.turn(true)
        XCTAssertFalse(shut.isOn)
        let link = try await opened(door)
        link.setStatus(.notOwned)
        link.kept(entry("a"))
        XCTAssertTrue(link.isOn)
        link.setStatus(.owned)
        link.kept(entry("b"))
        await link.sending?.value
        let titles = await door.titles
        XCTAssertEqual(titles, ["b"])
    }

    func test還不知道買了沒先拿著問到了才寫() async throws {
        let door = FakeCalendar()
        _ = try await opened(door)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let link = CalendarLink(door: door, defaults: defaults)
        link.kept(entry("a"))
        XCTAssertNil(link.sending)
        link.setStatus(.owned)
        await link.sending?.value
        let titles = await door.titles
        XCTAssertEqual(titles, ["a"])
    }

    func test清除之後關著也忘了寫過的() async throws {
        let link = try await opened(FakeCalendar())
        link.kept(entry("a"))
        await link.sending?.value
        link.reset()
        XCTAssertFalse(link.isOn)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertNil(defaults.object(forKey: CalendarLink.switchKey))
        XCTAssertNil(defaults.object(forKey: CalendarLink.writtenKey))
    }
}
