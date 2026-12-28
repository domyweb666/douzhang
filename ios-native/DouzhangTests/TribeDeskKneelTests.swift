@testable import Douzhang
import XCTest

/// 收下祭拜什麼時候建、什麼時候收掉（算法在 PixelKneelPlayTests）。
@MainActor
final class TribeDeskKneelTests: XCTestCase {
    private let now = GuideSample.now
    /// 不到十分鐘沒有包：這裡查的是沒有開包的演法（有包的在 TribeDeskSackTests）
    private let state = TribeSample.have(["t1": 9])

    private let face = BellToken(text: "+50", tint: TagTint(color: .red))

    private func makeDesk(measured: Bool = true) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(state, book: TribeBook(folder: nil, defaults: nil), now: now)
        if measured {
            desk.stage = PixelKneelStage(
                unit: 8,
                cols: 150,
                heightPx: 2182,
                horizonPx: 1272,
                scale: 3,
                width: 402
            )
        }
        return desk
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

    func test收下就排好場景沒量好就不演() throws {
        let desk = makeDesk()
        desk.beginKneel(kept(), at: 1000)
        let play = try XCTUnwrap(desk.kneel)
        XCTAssertEqual(play.plan.cue.start, 1000)
        XCTAssertEqual(play.plan.cue.amount, desk.snapshot?.lastGain?.amount)
        // 新手第一趟：拜完走去講話的地方
        XCTAssertNotNil(play.plan.cue.asker)
        XCTAssertEqual(desk.floor, TribeFloor(groundPx: 910, width: 402))
        let blind = makeDesk(measured: false)
        blind.beginKneel(kept(), at: 1000)
        XCTAssertNil(blind.kneel)
    }

    func test又開始計時走回去看不到了直接清掉() {
        let desk = makeDesk()
        desk.beginKneel(kept())
        desk.leftHome(.focus)
        XCTAssertNotNil(desk.kneel?.plan.cut)
        XCTAssertNil(desk.hushed)
        XCTAssertNil(desk.floor)
        desk.dropKneel()
        XCTAssertNil(desk.kneel)
        desk.beginKneel(kept(isStill: true))
        desk.leftHome(.focus)
        XCTAssertNil(desk.kneel)
    }

    func test大數字跟這一場同一下接手從原位或放手的地方掉() throws {
        let desk = makeDesk()
        desk.beginKneel(kept())
        XCTAssertEqual(desk.token?.token, face)
        XCTAssertEqual(desk.token?.midX, 200)
        var thrown = kept()
        thrown.toss = Toss(
            frame: CGRect(x: 140, y: 400, width: 160, height: 54),
            speed: 800,
            token: face,
            heldAt: 0
        )
        desk.beginKneel(thrown)
        XCTAssertEqual(desk.token?.midX, 220)
        let drop = try XCTUnwrap(desk.kneel?.plan.drop)
        let row = try XCTUnwrap(drop.token(at: 0)?.row)
        XCTAssertEqual(desk.token?.stage.y(row: row) ?? 0, 427, accuracy: 0.001)
    }

    func test大數字在又開始計時看不到了減少動態時不留著() {
        let desk = makeDesk()
        desk.beginKneel(kept())
        desk.leftHome(.focus)
        XCTAssertNil(desk.token)
        desk.beginKneel(kept())
        desk.dropKneel()
        XCTAssertNil(desk.token)
        desk.beginKneel(kept(isStill: true))
        XCTAssertNotNil(desk.kneel)
        XCTAssertNil(desk.token)
    }

    func test換頁跟這一場同一下開始中途收掉直接是換好的樣子() {
        let begun = now - 50 * Params.msPerMinute
        let run = FocusRun(typeId: "t1", len: 50, startedAt: begun, endAt: now)
        let desk = makeDesk()
        var given = kept()
        given.faces = BellFaces(state, run: run, gain: nil, draft: "", now: now)
        desk.beginKneel(given, at: 1000)
        XCTAssertEqual(desk.turn?.start, desk.kneel?.plan.cue.start)
        XCTAssertEqual(desk.turn?.cells, 50)
        XCTAssertNil(desk.turn?.hold(.stock))
        desk.leftHome(.focus)
        XCTAssertNil(desk.turn)
        desk.beginKneel(kept())
        desk.dropKneel()
        XCTAssertNil(desk.turn)
        // 減少動態：直接換頁
        desk.beginKneel(kept(isStill: true))
        XCTAssertNil(desk.turn)
    }

    func test數字等落地才加中途收掉直接是總數() {
        let desk = makeDesk()
        desk.beginKneel(kept())
        let gain = desk.snapshot?.lastGain
        let parts = [GroveShare(goods: .grain, amount: 9)]
        XCTAssertEqual(desk.owing, TribeOwing(parts: parts, left: gain?.amount ?? 0))
        desk.leftHome(.focus)
        XCTAssertNil(desk.owing)
        desk.beginKneel(kept())
        desk.dropKneel()
        XCTAssertNil(desk.owing)
        desk.beginKneel(kept(isStill: true))
        XCTAssertNil(desk.owing)
    }

    func test落地與最後一拜收掉之後不再發() async throws {
        let desk = makeDesk()
        desk.beginKneel(kept())
        desk.dropKneel()
        try await Task.sleep(for: .seconds(1.5))
        XCTAssertEqual(desk.feel, TribeRitePulse())
        desk.beginKneel(kept())
        try await Task.sleep(for: .seconds(1.5))
        await CloudStage.until("落地、換好頁") { desk.feel.landed > 0 && desk.turn == nil }
        XCTAssertNotNil(desk.feel.struck)
        // 第一包那一震剛好一次
        XCTAssertEqual(desk.feel.landed, 1)
        XCTAssertNil(desk.turn)
        desk.dropKneel()
    }

    /// 很久才收、直接回待機：那句話等物資落地才講
    private func home() -> TribeKept {
        var given = kept()
        given.isResting = false
        // 跟 state 那一趟一樣長：差太多分鐘會被當成很久以前的，不講
        given.now = November.bean(1, 8, 0, len: 9).keptAt + 1000
        return given
    }

    func test那句話還沒講就看不到了補講一次() {
        let desk = makeDesk()
        desk.beginKneel(home())
        XCTAssertNil(desk.toast)
        desk.dropKneel(speaks: true)
        XCTAssertNil(desk.kneel)
        let line = desk.toast
        XCTAssertNotNil(line)
        desk.dropKneel(speaks: true)
        XCTAssertEqual(desk.toast, line)
    }

    func test又開始計時部落關掉換到休息都不補講() {
        let off = makeDesk()
        off.beginKneel(home())
        off.dropKneel()
        off.dropKneel(speaks: true)
        XCTAssertNil(off.toast)
        // 走回去的路上才看不到
        let busy = makeDesk()
        busy.beginKneel(home())
        busy.leftHome(.focus)
        XCTAssertNotNil(busy.kneel)
        busy.dropKneel(speaks: true)
        XCTAssertNil(busy.toast)
        // 休息那一頁自己會寫
        let rest = makeDesk()
        rest.beginKneel(kept())
        rest.dropKneel(speaks: true)
        XCTAssertNil(rest.toast)
    }

    func test物資落地講過了看不到時不再講一次() async throws {
        let desk = makeDesk()
        desk.beginKneel(home())
        try await Task.sleep(for: .seconds(1.5))
        await CloudStage.until("物資落地") { desk.toast != nil }
        let line = try XCTUnwrap(desk.toast)
        desk.dropKneel(speaks: true)
        XCTAssertEqual(desk.toast, line)
    }

    func test定格換頁那一張太陽在一半() {
        let desk = makeDesk()
        desk.pose(.turn)
        XCTAssertEqual(desk.turn?.hold(.words), PixelTurn.sunHalf)
        XCTAssertEqual(desk.turn?.sky(top: 9).hold, PixelTurn.sunHalf)
        XCTAssertNotNil(desk.token)
        desk.pose(.land)
        XCTAssertNil(desk.turn)
    }

    func test收下的當下算過的那一份紀錄只跳過一次() {
        let desk = makeDesk()
        XCTAssertFalse(desk.tookKept(state.days))
        desk.keptDays = state.days
        XCTAssertTrue(desk.tookKept(state.days))
        XCTAssertFalse(desk.tookKept(state.days))
    }
}
