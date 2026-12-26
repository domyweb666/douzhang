@testable import Douzhang
import XCTest

/// 按開始的日落日出什麼時候建、什麼時候收掉（算法在 PixelSunupTests、PixelWatchTests）。
@MainActor
final class TribeDeskSunupTests: XCTestCase {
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
                width: 402
            )
        }
        return desk
    }

    private var press: HomeIdleFaces {
        var frames = IdleFrames()
        frames.sunFoot = 210
        return HomeIdleFaces(
            type: Machine.typeOf(state, "t1"),
            len: 25,
            era: .stone,
            ready: 0,
            frames: frames
        )
    }

    private var kept: TribeKept {
        TribeKept(home: .zero, toss: nil, isResting: true, isStill: false, now: now)
    }

    func test看著按下去的才演() throws {
        let desk = makeDesk()
        desk.leftHome(.focus)
        XCTAssertNil(desk.sunup.play)
        for phase in [Phase.idle, .bell, .rest] {
            desk.leftHome(phase, press: press)
            XCTAssertNil(desk.sunup.play)
        }
        desk.leftHome(.focus, press: press)
        let play = try XCTUnwrap(desk.sunup.play)
        XCTAssertNotNil(play.faces)
        XCTAssertNil(play.turned)
        XCTAssertEqual(play.watch?.cols, 150)
        desk.dropSunup()
    }

    func test場景沒量好不演() {
        let desk = makeDesk(measured: false)
        desk.leftHome(.focus, press: press)
        XCTAssertNil(desk.sunup.play)
    }

    func test太陽從待機量到的位置沉下去演完天空就停() throws {
        let desk = makeDesk()
        desk.leftHome(.focus, press: press)
        var play = try XCTUnwrap(desk.sunup.play)
        guard case let .sunup(sky)? = play.sky(foot: 99) else {
            XCTFail("天空沒有在演")
            return
        }
        XCTAssertEqual(sky.clockFoot, 210)
        play.faces = nil
        guard case let .sunup(blind)? = play.sky(foot: 99) else {
            XCTFail("天空沒有在演")
            return
        }
        XCTAssertEqual(blind.clockFoot, 99)
        play.isRisen = true
        XCTAssertNil(play.sky(foot: 99))
        desk.dropSunup()
    }

    func test還在跪拜的走回去不看日出太陽照演() throws {
        let desk = makeDesk()
        desk.beginKneel(kept)
        desk.leftHome(.focus, press: press)
        XCTAssertNotNil(desk.kneel?.plan.cut)
        XCTAssertNil(desk.turn)
        let play = try XCTUnwrap(desk.sunup.play)
        XCTAssertEqual(play.watch?.seats.count, 0)
        // 換頁才剛開始轉：從那裡接
        XCTAssertLessThan(try XCTUnwrap(play.turned), 1)
        desk.dropSunup()
        desk.dropKneel()
    }

    func test正在講話的走回去不看日出() throws {
        let desk = makeDesk()
        XCTAssertTrue(desk.isTalking)
        desk.leftHome(.focus, press: press)
        XCTAssertNotNil(desk.hushed)
        XCTAssertEqual(try XCTUnwrap(desk.sunup.play).watch?.skipped, 0)
        desk.dropSunup()
    }

    func test有演的那一次地平線先不放() {
        let desk = makeDesk()
        desk.beginKneel(kept)
        let floor = desk.floor
        XCTAssertNotNil(floor)
        desk.leftHome(.focus, press: press)
        XCTAssertEqual(desk.floor, floor)
        desk.leftHome(.focus)
        XCTAssertNil(desk.floor)
        desk.dropSunup()
        desk.dropKneel()
    }

    /// 剛開 app 第一趟：還沒收過，地平線照待機那時量到的
    func test地平線照待機最後那一刻的() {
        let desk = makeDesk()
        XCTAssertNil(desk.floor)
        let idle = TribeFloor(groundPx: 880, width: 402)
        var given = press
        given.frames.floor = idle
        desk.leftHome(.focus, press: given)
        XCTAssertEqual(desk.floor, idle)
        // 換頁前量的才算數：desk.stage 這時候可能已經是計時中那一頁的
        XCTAssertNotEqual(desk.stage?.floor, idle)
        // 沒有看著按的照舊放開
        desk.leftHome(.focus)
        XCTAssertNil(desk.floor)
        desk.dropSunup()
    }

    func test收掉就沒有了又按一次從頭來() async throws {
        let desk = makeDesk()
        desk.leftHome(.focus, press: press)
        desk.dropSunup()
        XCTAssertNil(desk.sunup.play)
        XCTAssertNil(desk.sunup.task)
        try await Task.sleep(for: .seconds(1))
        desk.leftHome(.focus, press: press)
        // 前一次的收尾不會收到這一次
        try await Task.sleep(for: .seconds(0.8))
        XCTAssertEqual(desk.sunup.play?.isRisen, false)
        try await Task.sleep(for: .seconds(1))
        XCTAssertNotEqual(desk.sunup.play?.isRisen, false)
        desk.dropSunup()
    }

    func test定格的那一份不收掉() throws {
        let desk = makeDesk()
        desk.pose(sunup: .fall)
        let play = try XCTUnwrap(desk.sunup.play)
        XCTAssertEqual(play.hold, PixelSunupMoment.fall.past)
        XCTAssertEqual(play.watch?.hold, PixelSunupMoment.fall.past)
        XCTAssertNil(play.faces)
        XCTAssertNil(desk.sunup.task)
    }

    func test按下的那一份只給一次() {
        FeelCues.shared.hold(press)
        XCTAssertNotNil(FeelCues.shared.takePress())
        XCTAssertNil(FeelCues.shared.takePress())
    }
}
