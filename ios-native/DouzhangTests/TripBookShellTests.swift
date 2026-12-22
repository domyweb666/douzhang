@testable import Douzhang
import XCTest

/// 殼開始一顆時記不記出門（AppModel.sendOff；畫面那頭是 TripWatch）。真的 AppModel、真的存檔。
@MainActor
final class TripBookShellTests: XCTestCase {
    private let suite = "TripBookShellTests-" + UUID().uuidString

    override func tearDownWithError() throws {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    /// 部落的開關存在這條測試自己的 UserDefaults。
    private func tribe(isOn: Bool = true) -> TribeBook {
        let book = TribeBook(folder: nil, defaults: UserDefaults(suiteName: suite))
        book.isOn = isOn
        return book
    }

    private func focusing() -> AppState {
        Machine.start(Store.blank(), now: TimeText.nowMillis())
    }

    func test部落開著記出門沒在計時不記() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let shell = try await AppShell.open(stage, focusing())
        defer { shell.close() }
        let trips = TripBook(folder: nil)
        // 還沒接上（attach）也記得到：從鎖定畫面叫醒的那一種
        XCTAssertNil(shell.model.trips)
        shell.model.sendOff(trips, tribe: tribe())
        let id = try XCTUnwrap(shell.model.state.focusRun?.id)
        XCTAssertEqual(trips.sheet.orders.keys.sorted(), [id])
        let drawn = trips.sheet
        for _ in 0 ..< 20 {
            shell.model.sendOff(trips, tribe: tribe())
        }
        XCTAssertEqual(trips.sheet, drawn)
        shell.model.stopEarly()
        shell.model.sendOff(trips, tribe: tribe())
        XCTAssertEqual(trips.sheet.orders.keys.sorted(), [id])
    }

    func test部落關著開始的不記途中打開也不補() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let shell = try await AppShell.open(stage, focusing())
        defer { shell.close() }
        let trips = TripBook(folder: nil)
        shell.model.sendOff(trips, tribe: tribe(isOn: false))
        XCTAssertTrue(trips.sheet.isEmpty)
        shell.model.sendOff(trips, tribe: tribe())
        XCTAssertTrue(trips.sheet.isEmpty)
    }

    /// 休息完自動開始，app 沒開；打開時那一顆已經到點在等收下。
    func test沒開app時自動開始又到點的那顆照記() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let now = TimeText.nowMillis()
        var state = Store.blank()
        state.settings.autoNext = true
        state.current = .rest(RestRun(
            typeId: state.settings.typeId,
            len: 25,
            restStart: now - 180 * Moment.minute,
            endAt: now - 175 * Moment.minute,
            long: false,
            msg: ""
        ))
        let shell = try await AppShell.open(stage, state)
        defer { shell.close() }
        XCTAssertEqual(Machine.phaseOf(shell.model.state, now: now), .bell)
        let trips = TripBook(folder: nil)
        shell.model.sendOff(trips, tribe: tribe())
        let id = try XCTUnwrap(shell.model.state.focusRun?.id)
        XCTAssertEqual(trips.sheet.orders.keys.sorted(), [id])
    }
}
