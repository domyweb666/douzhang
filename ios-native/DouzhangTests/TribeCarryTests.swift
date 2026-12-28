@testable import Douzhang
import XCTest

/// 收下的接線：先算這一包先裝什麼、再收、真的多一趟才記。哪一條路收的，份數都一樣。
@MainActor
final class TribeCarryTests: XCTestCase {
    private var folder = URL.temporaryDirectory

    override func setUp() async throws {
        folder = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: folder)
    }

    /// 一趟 25 分鐘、剛響，前面沒收過
    private func ringing() -> AppState {
        let now = TimeText.nowMillis()
        var state = Machine.start(Store.blank(), now: now - 26 * Params.msPerMinute, typeId: "t2")
        state = Machine.setDraft(state, text: "")
        return state
    }

    private func open(_ stage: CloudStage) async throws -> AppShell {
        try await AppShell.open(stage, ringing())
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: nil)
    }

    private func total(_ state: AppState, _ book: TribeBook) -> Int {
        GroveTally(state, sheet: book.sheet).flow.raw.values.reduce(0, +)
    }

    func test照收下前那一份記畫面寫的就是帶回來的() async throws {
        let stage = CloudStage()
        let model = try await open(stage).model
        let mine = book()
        model.attach(mine)
        let run = try XCTUnwrap(model.state.focusRun)
        let now = TimeText.nowMillis()
        let plan = Grove.plan(mine.shot(model.state, now: now))
        XCTAssertFalse(plan.isEmpty)
        let trip = HomeYield.trip(of: run, typeId: "t2")
        let amount = HomeYield.amount(model.state, book: mine, trip: trip)
        let seen = Grove.shares(amount, typeId: "t2", loads: plan)

        model.keep(text: "", plan: plan)

        let last = try XCTUnwrap(Tribe.sortedBeans(model.state).last)
        XCTAssertEqual(mine.loads, [Tribe.key(of: last): plan])
        // 面板、休息那一行（lastGain）與倉庫（grove）從同一份算
        let shot = mine.shot(model.state, now: TimeText.nowMillis())
        XCTAssertEqual(shot.lastGain?.sure, seen)
        XCTAssertEqual(shot.stocks.reduce(0) { $0 + $1.balance }, shot.lastGain?.amount)
    }

    func test錶上收的沒有帶畫面那一份也會先算() async throws {
        let stage = CloudStage()
        let model = try await open(stage).model
        let mine = book()
        model.attach(mine)
        let plan = Grove.plan(mine.shot(model.state, now: TimeText.nowMillis()))
        model.keep(text: "")
        XCTAssertEqual(mine.loads.values.first, plan)
    }

    func test小本子還沒接上就收的接上再補份數一樣() async throws {
        let stage = CloudStage()
        let model = try await open(stage).model
        let mine = book()
        model.keep(text: "")
        XCTAssertTrue(mine.loads.isEmpty)
        let plain = total(model.state, mine)
        model.attach(mine)
        XCTAssertEqual(mine.loads.count, 1)
        XCTAssertEqual(total(model.state, mine), plain)
    }

    func test沒有在鈴響與部落關著都不記() async throws {
        let stage = CloudStage()
        let model = try await open(stage).model
        let mine = book()
        mine.isOn = false
        model.attach(mine)
        model.keep(text: "")
        XCTAssertTrue(mine.loads.isEmpty)
        mine.isOn = true
        let plan = [GroveLoad(goods: .wood, upto: 40)]
        // 已經收過了：再按一次紀錄沒有多，不記
        model.keep(text: "", plan: plan)
        XCTAssertTrue(mine.loads.isEmpty)
    }

    func test背景寫完重開還在接著當場寫的不會被蓋掉() {
        let mine = book()
        let plan = [GroveLoad(goods: .wood, upto: 40)]
        mine.keep(loads: plan, tripKey: "r1700000000000")
        XCTAssertNil(mine.cloudSheet)
        mine.flush()
        XCTAssertNotNil(mine.cloudSheet)
        XCTAssertEqual(book().loads, ["r1700000000000": plan])

        mine.keep(loads: plan, tripKey: "r1700000000001")
        mine.pin("earth:1", now: TribeSample.now)
        mine.flush()
        let again = book()
        XCTAssertEqual(again.loads.count, 2)
        XCTAssertEqual(again.pinned?.item, "earth:1")
    }
}
