@testable import Douzhang
import XCTest

/// 換時代什麼時候建、每一種怎麼收、收掉之後是什麼樣子（走到哪在 PixelEraPlayTests）。
/// 一天一顆 300 分：第 4 顆滿 20 小時到農耕，第 16 顆滿 80 小時到青銅。
@MainActor
final class TribeDeskEpochTests: XCTestCase {
    private let now = GuideSample.now
    private lazy var book = TribeBook(folder: nil, defaults: nil)
    private let farming = WordsTribeUI.eraOpened(.farming)

    private func makeDesk(days: Int = 3) -> TribeDesk {
        let desk = TribeDesk(mapped: false)
        refresh(desk, days: days)
        desk.stage = PixelKneelStage(
            unit: 8,
            cols: 150,
            heightPx: 2182,
            horizonPx: 1272,
            scale: 3,
            width: 402,
            lines: [1272, 1400, 1272, 1272, 1272]
        )
        return desk
    }

    private func refresh(_ desk: TribeDesk, days: Int) {
        desk.refresh(TribeSample.daily(days, len: 300), book: book, now: now)
    }

    /// 收下第 days 顆，跟 HomeRunPage.kneel 同一個順序
    private func keep(
        _ desk: TribeDesk,
        days: Int = 4,
        isResting: Bool = true,
        isStill: Bool = false,
        at start: Double = Date.now.timeIntervalSinceReferenceDate
    ) {
        let era = desk.snapshot?.era
        refresh(desk, days: days)
        let last = November.bean(days, 8, 0, len: 300).keptAt
        desk.beginKneel(
            TribeKept(
                home: .zero,
                toss: nil,
                isResting: isResting,
                isStill: isStill,
                now: last + 1000,
                era: era
            ),
            at: start
        )
    }

    private func drop(_ desk: TribeDesk) {
        desk.dropSunup()
        desk.dropKneel()
    }

    // MARK: 什麼時候建

    func test收下的那一趟換了時代才有() throws {
        let desk = makeDesk()
        keep(desk)
        let play = try XCTUnwrap(desk.epoch.play)
        XCTAssertEqual(play.plan.cue.from, .stone)
        XCTAssertEqual(play.plan.cue.into, .farming)
        XCTAssertEqual(play.plan.cue.kneel, desk.kneel?.plan)
        XCTAssertEqual(desk.plateEra, .stone)
        drop(desk)
        // 下一趟沒有換
        keep(desk, days: 5)
        XCTAssertNotNil(desk.kneel)
        XCTAssertNil(desk.epoch.play)
        XCTAssertEqual(desk.plateEra, .farming)
        drop(desk)
    }

    func test同步與匯入不建() {
        let desk = makeDesk()
        refresh(desk, days: 16)
        XCTAssertEqual(desk.snapshot?.era, .bronze)
        XCTAssertNil(desk.epoch.play)
        XCTAssertEqual(desk.plateEra, .bronze)
        // 匯入時就換好了，之後收下的那一趟沒有往前
        keep(desk, days: 17)
        XCTAssertNil(desk.epoch.play)
        drop(desk)
    }

    func test一次跨兩個時代直接從舊的到最新的() throws {
        let desk = makeDesk()
        keep(desk, days: 16)
        let cue = try XCTUnwrap(desk.epoch.play).plan.cue
        XCTAssertEqual(cue.from, .stone)
        XCTAssertEqual(cue.into, .bronze)
        XCTAssertEqual(cue.was.rows, TribeRule.shownRows(.stone))
        XCTAssertEqual(cue.now.rows, TribeRule.shownRows(.bronze))
        drop(desk)
    }

    func test場景沒量好不演() {
        let desk = makeDesk()
        desk.stage = nil
        keep(desk)
        XCTAssertNil(desk.epoch.play)
    }

    func test地平線整段用比較低的那一條() throws {
        let desk = makeDesk()
        keep(desk)
        XCTAssertEqual(desk.floor, TribeFloor(groundPx: 782, width: 402))
        let cue = try XCTUnwrap(desk.epoch.play).plan.cue
        XCTAssertEqual(cue.was.horizonPx, 1400)
        XCTAssertEqual(cue.now.horizonPx, 1400)
        XCTAssertEqual(cue.kneel.cue.cols, cue.now.cols)
        // 收掉也不放開：放開就會跳
        drop(desk)
        XCTAssertEqual(desk.floor, TribeFloor(groundPx: 782, width: 402))
    }

    // MARK: 怎麼收

    func test看不到了跟祭拜一起清掉牌子是新的() {
        let desk = makeDesk()
        keep(desk)
        desk.dropKneel(speaks: true)
        XCTAssertNil(desk.epoch.play)
        XCTAssertNil(desk.epoch.task)
        XCTAssertEqual(desk.plateEra, .farming)
        // 休息那頁自己會寫
        XCTAssertNil(desk.toast)
    }

    func test還在跪拜就又按開始整個清掉照原本的走回去() {
        let desk = makeDesk()
        keep(desk)
        desk.leftHome(.focus)
        XCTAssertNil(desk.epoch.play)
        XCTAssertNotNil(desk.kneel?.plan.cut)
        drop(desk)
    }

    func test演到一半又按開始景是新的村民走回去() throws {
        let desk = makeDesk()
        keep(desk, at: 1000)
        let rises = try XCTUnwrap(desk.kneel).plan.rises
        drop(desk)
        refresh(desk, days: 3)
        let time = Date.now.timeIntervalSinceReferenceDate
        keep(desk, at: time - rises - 2)
        desk.leftHome(.focus)
        XCTAssertNil(desk.kneel)
        XCTAssertNil(desk.hushed)
        XCTAssertNil(desk.token)
        let play = try XCTUnwrap(desk.epoch.play)
        XCTAssertNotNil(play.plan.cut)
        XCTAssertNil(play.scenery)
        XCTAssertFalse(play.showsBanner)
        XCTAssertEqual(desk.plateEra, .farming)
        // 又按一次開始：已經收過了，整個清掉
        desk.leftHome(.focus)
        XCTAssertNil(desk.epoch.play)
    }

    func test走回去的不看日出() throws {
        let desk = makeDesk()
        keep(desk, at: 1000)
        let start = try XCTUnwrap(desk.epoch.play).plan.start
        XCTAssertTrue(desk.cutEpoch(at: start + 2))
        let state = TribeSample.daily(4, len: 300)
        let press = HomeIdleFaces(
            type: Machine.typeOf(state, "t1"),
            len: 25,
            era: .farming,
            ready: 0,
            frames: IdleFrames()
        )
        desk.beginSunup(press, turned: nil, at: start + 2)
        XCTAssertEqual(desk.sunup.play?.watch?.seats.count, 0)
        drop(desk)
    }

    func test重算之後對不上就不演() {
        let desk = makeDesk()
        keep(desk)
        refresh(desk, days: 3)
        XCTAssertNil(desk.epoch.play)
        keep(desk)
        // 別台又收了幾顆，還在同一個時代：照演
        refresh(desk, days: 5)
        XCTAssertNotNil(desk.epoch.play)
        refresh(desk, days: 16)
        XCTAssertNil(desk.epoch.play)
        drop(desk)
    }

}

/// 那句話與蓋東西
extension TribeDeskEpochTests {
    func test還沒講就收掉一句講完() {
        let desk = makeDesk()
        keep(desk, isResting: false)
        desk.dropKneel(speaks: true)
        XCTAssertEqual(desk.toast?.text.hasSuffix(farming), true)
    }

    func test先只講換到什麼收掉時補講新時代() throws {
        let desk = makeDesk()
        keep(desk, isResting: false)
        let gain = try XCTUnwrap(desk.snapshot?.lastGain)
        desk.greet(now: gain.time + 1000)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gain(gain))
        XCTAssertTrue(desk.epoch.owes)
        desk.dropEpoch(speaks: true)
        XCTAssertEqual(desk.toast?.text, farming)
        drop(desk)
    }

    func test減少動態沒有震動與聲音那句話一次講完() async throws {
        let desk = makeDesk()
        keep(desk, isResting: false, isStill: true)
        XCTAssertEqual(desk.plateEra, .farming)
        try await Task.sleep(for: .seconds(0.5))
        let play = try XCTUnwrap(desk.epoch.play)
        XCTAssertTrue(play.showsBanner)
        XCTAssertEqual(desk.toast?.text.hasSuffix(farming), true)
        XCTAssertFalse(desk.epoch.owes)
        XCTAssertEqual(desk.feel, TribeRitePulse())
        try await Task.sleep(for: .seconds(Tokens.Era.stillTime))
        XCTAssertNil(desk.epoch.play)
        drop(desk)
    }

    func test演的時候蓋東西直接蓋好不疊() throws {
        let desk = makeDesk()
        desk.watch(UUID(), isOn: true)
        keep(desk)
        let offers = desk.snapshot?.offers ?? []
        let offer = try XCTUnwrap(offers.first { $0.typeId == "t1" && $0.tier == 0 })
        desk.tap(0)
        desk.start(offer, state: TribeSample.daily(4, len: 300), book: book, now: now)
        XCTAssertNil(desk.raising.play)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertNotNil(desk.epoch.play)
        drop(desk)
    }
}
