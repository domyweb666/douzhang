@testable import Douzhang
import XCTest

/// 收下之後開包什麼時候建、跟祭拜怎麼接、每一種怎麼收掉（時間表在 SackPlanTests）。
@MainActor
final class TribeDeskSackTests: XCTestCase {
    private let now = GuideSample.now
    /// 25 分、查表是 C：最短的那一種
    private let state = TribeSample.have(["t1": 25])
    private let face = BellToken(text: "+25", tint: TagTint(color: .red))

    private func makeDesk(_ given: AppState? = nil) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(given ?? state, book: TribeBook(folder: nil, defaults: nil), now: now)
        desk.stage = PixelKneelStage(
            unit: 8,
            cols: 150,
            heightPx: 2182,
            horizonPx: 1272,
            scale: 3,
            width: 402
        )
        return desk
    }

    private func graded(_ letter: Character) -> AppState {
        var state = Store.blank()
        let bean = SackSample.bean(letter, at: Moment.local(2026, 11, 3, 9), len: 45)
        state.days[Sample.key(3)] = DayRecord(beans: [bean], voids: [])
        return state
    }

    private func kept(isStill: Bool = false) -> TribeKept {
        TribeKept(
            home: CGRect(x: 120, y: 240, width: 160, height: 54),
            toss: nil,
            isResting: true,
            isStill: isStill,
            now: now,
            token: face
        )
    }

    // MARK: 接在祭拜前面

    func test有包的先開包祭拜等字母蓋到才開始() throws {
        let desk = makeDesk()
        desk.beginKneel(kept())
        let play = try XCTUnwrap(desk.sack)
        let kneel = try XCTUnwrap(desk.kneel)
        XCTAssertEqual(play.plan.cue.start, kneel.plan.cue.start)
        XCTAssertEqual(kneel.plan.cue.opens, play.plan.hit)
        XCTAssertEqual(kneel.sack, play.plan)
        // +N 不往下掉，數字從收下前那一份開始
        XCTAssertNil(desk.token)
        let parts = [GroveShare(goods: .grain, amount: 25)]
        XCTAssertEqual(desk.owing, TribeOwing(parts: parts, left: 25))
        desk.dropKneel()
    }

    func test祭拜照等級分輕重() {
        for (letter, bows) in [("C", 1), ("B", 2), ("A", 3), ("S", 3)] {
            let desk = makeDesk(graded(Character(letter)))
            desk.beginKneel(kept())
            XCTAssertEqual(desk.kneel?.plan.bows, bows, letter)
            XCTAssertEqual(desk.sack?.plan.cue.total, desk.snapshot?.lastGain?.amount, letter)
            desk.dropKneel()
        }
    }

    func test大數字跟鈴響的字一起在原位淡掉拖著放開的在放手的地方() {
        let run = FocusRun(typeId: "t1", len: 25, startedAt: now - 25 * Moment.minute, endAt: now)
        let desk = makeDesk()
        var given = kept()
        given.faces = BellFaces(state, run: run, gain: nil, draft: "", now: now)
        desk.beginKneel(given)
        XCTAssertEqual(desk.turn?.faces?.token, face)
        XCTAssertEqual(desk.turn?.faces?.tokenFrame, given.home)
        let there = CGRect(x: 140, y: 400, width: 160, height: 54)
        given.toss = Toss(frame: there, speed: 800, token: face, heldAt: 0)
        desk.beginKneel(given)
        XCTAssertEqual(desk.turn?.faces?.tokenFrame, there)
        desk.dropKneel()
    }

    func test不到十分鐘的沒有包照原本的演() {
        let desk = makeDesk(TribeSample.have(["t1": 9]))
        desk.beginKneel(kept())
        XCTAssertNil(desk.sack)
        XCTAssertNil(desk.kneel?.plan.cue.opens)
        XCTAssertNotNil(desk.token)
        desk.dropKneel()
    }

    func test同步與匯入進來的不演() {
        let desk = makeDesk()
        desk.refresh(graded("S"), book: TribeBook(folder: nil, defaults: nil), now: now)
        XCTAssertNotNil(desk.snapshot?.lastGain?.sack)
        XCTAssertNil(desk.sack)
        XCTAssertNil(desk.owing)
    }

    func test減少動態只有面板數字直接是總數() {
        let desk = makeDesk()
        desk.beginKneel(kept(isStill: true))
        XCTAssertEqual(desk.sack?.plan.cue.isStill, true)
        XCTAssertNil(desk.kneel?.plan.cue.opens)
        XCTAssertNil(desk.owing)
        desk.dropKneel()
    }

    // MARK: 數字、震動

    func test數字照面板加一次最後是總數震一次不多震() async throws {
        let desk = makeDesk()
        desk.beginKneel(kept())
        let ends = try XCTUnwrap(desk.sack).plan.baseEnds
        try await Task.sleep(for: .seconds(ends + 0.6))
        await CloudStage.until("數完") { desk.owing == nil && desk.feel.struck != nil }
        XCTAssertEqual(desk.feel.stamped, 1)
        XCTAssertEqual(desk.feel.shown, 0)
        // 第一包落地不另外震
        XCTAssertNotNil(desk.feel.struck)
        XCTAssertEqual(desk.feel.landed, 0)
        desk.dropKneel()
    }

    // MARK: 跳過、收掉

    func test演到一半點一下直接是結果再點一下收掉() async throws {
        let desk = makeDesk()
        desk.beginKneel(kept())
        let play = try XCTUnwrap(desk.sack)
        let plan = desk.kneel?.plan
        let start = play.plan.cue.start
        desk.skipSack(at: start + 0.2)
        XCTAssertEqual(desk.sack?.skipped, start + 0.2)
        XCTAssertNil(desk.owing)
        // 祭拜不跟著跳
        XCTAssertEqual(desk.kneel?.plan, plan)
        XCTAssertNil(desk.kneel?.sack)
        desk.skipSack(at: start + 0.3)
        XCTAssertEqual(desk.sack?.closed, start + 0.3)
        // 淡完真的拿掉，跳過之後聲音與震動都不再來
        try await Task.sleep(for: .seconds(1))
        await CloudStage.until("面板淡完") { desk.sack == nil }
        XCTAssertEqual(desk.feel.stamped, 0)
        desk.dropKneel()
    }

    func test按開始進地窖切走當場收掉不補演() async throws {
        for isStart in [true, false] {
            let desk = makeDesk()
            desk.beginKneel(kept())
            if isStart {
                desk.leftHome(.focus)
            } else {
                desk.dropKneel(speaks: true)
            }
            XCTAssertNil(desk.sack)
            XCTAssertNil(desk.kneel?.sack)
            XCTAssertNil(desk.owing)
            let feel = desk.feel
            try await Task.sleep(for: .seconds(1))
            XCTAssertNil(desk.sack)
            XCTAssertEqual(desk.feel, feel)
            desk.dropKneel()
        }
    }

    func test祭拜演完面板還停著按開始也收掉() {
        let desk = makeDesk()
        desk.beginKneel(kept(isStill: true))
        desk.kneel = nil
        XCTAssertNotNil(desk.sack)
        desk.leftHome(.focus)
        XCTAssertNil(desk.sack)
    }

    func test又收一趟換成新的那一包() {
        let desk = makeDesk()
        desk.beginKneel(kept(), at: Date.now.timeIntervalSinceReferenceDate - 1)
        let old = desk.sack
        desk.beginKneel(kept())
        XCTAssertNotNil(desk.sack)
        XCTAssertNotEqual(desk.sack, old)
        desk.refresh(
            TribeSample.have(["t1": 9]),
            book: TribeBook(folder: nil, defaults: nil),
            now: now
        )
        desk.beginKneel(kept())
        XCTAssertNil(desk.sack)
        desk.dropKneel()
    }

    // MARK: 鈴響時舉籃子的

    func test舉籃子的挑一次收下就放下來() {
        let desk = makeDesk()
        desk.pickPorter(folk: 0)
        XCTAssertNil(desk.porter)
        desk.pickPorter(folk: 3)
        XCTAssertNotNil(desk.porter)
        desk.beginKneel(kept())
        XCTAssertNil(desk.porter)
        desk.dropKneel()
    }
}

/// 收下之前的數字不含開包（KK 1.6）：鈴響的 +N 不能先洩漏等級，也不能因為假的那一趟輪到保底就多寫。
@MainActor
final class HomeYieldBagTests: XCTestCase {
    func test輪到保底的那一趟還是一分鐘一份() {
        var state = Store.blank()
        state.days[Sample.key(3)] = DayRecord(beans: SackSample.hourly("CCC"), voids: [])
        // 真的收下會是 B：多兩成
        var after = state
        after.days[Sample.key(3)]?.beans = SackSample.hourly("CCCC")
        XCTAssertEqual(Tribe.lastGain(after)?.sack?.grade, .b)
        XCTAssertEqual(gained(state), 25)
    }

    func test前面的趟多帶多少都不影響() {
        for text in ["", "S", "SAB", "CCCS", "CCCCCCC"] {
            var state = Store.blank()
            state.days[Sample.key(3)] = DayRecord(beans: SackSample.hourly(text), voids: [])
            XCTAssertEqual(gained(state), 25, text)
        }
    }

    private func gained(_ state: AppState) -> Int {
        let trip = HomeYield.Trip(
            typeId: "t1",
            len: 25,
            dayKey: Sample.key(3),
            keptAt: Moment.local(2026, 11, 3, 20)
        )
        return HomeYield.amount(state, tree: TreeLog(), trip: trip)
    }
}
