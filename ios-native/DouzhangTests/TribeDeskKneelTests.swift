@testable import Douzhang
import XCTest

/// 收下祭拜什麼時候建、什麼時候收掉（算法在 PixelKneelPlayTests）。
@MainActor
final class TribeDeskKneelTests: XCTestCase {
    private let now = GuideSample.now
    private let state = TribeSample.have(["t1": 25])

    private func makeDesk(measured: Bool = true) -> TribeDesk {
        let desk = TribeDesk(mapped: false)
        desk.refresh(state, book: TribeBook(folder: nil, defaults: nil), now: now)
        if measured {
            desk.stage = PixelKneelStage(
                unit: 8,
                cols: 150,
                heightPx: 2182,
                horizonPx: 1272,
                scale: 3,
                width: 402,
                horizonY: 424
            )
        }
        return desk
    }

    private func kept(isStill: Bool = false) -> TribeKept {
        TribeKept(home: .zero, toss: nil, isResting: true, isStill: isStill, now: now)
    }

    func test收下就排好場景沒量好就不演() throws {
        let desk = makeDesk()
        desk.beginKneel(kept(), at: 1000)
        let play = try XCTUnwrap(desk.kneel)
        XCTAssertEqual(play.plan.cue.start, 1000)
        XCTAssertEqual(play.plan.cue.amount, desk.snapshot?.lastGain?.amount)
        // 新手第一趟：拜完走去講話的地方
        XCTAssertNotNil(play.plan.cue.asker)
        XCTAssertEqual(desk.floorY(width: 402), 424)
        XCTAssertNil(desk.floorY(width: 300))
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
        XCTAssertNil(desk.floorY(width: 402))
        desk.dropKneel()
        XCTAssertNil(desk.kneel)
        desk.beginKneel(kept(isStill: true))
        desk.leftHome(.focus)
        XCTAssertNil(desk.kneel)
    }

    func test收下的當下算過的那一份紀錄只跳過一次() {
        let desk = makeDesk()
        XCTAssertFalse(desk.tookKept(state.days))
        desk.keptDays = state.days
        XCTAssertTrue(desk.tookKept(state.days))
        XCTAssertFalse(desk.tookKept(state.days))
    }
}
