@testable import Douzhang
import XCTest

private let art = Tokens.Era.self

/// 換時代時的村民：接在跪拜後面、嚇一跳、換衣服、歡呼、走回去，中間不瞬移。
final class PixelEraFolkTests: XCTestCase {
    /// 不一樣的收下時刻、人數、寬度
    private func plans() throws -> [PixelEraPlan] {
        try KneelSample.starts.enumerated().map { turn, start in
            let step = EraSample.steps[turn % EraSample.steps.count]
            let folk = [1, 2, 3, 5, 7, 8][turn % 6]
            let size = EraSample.sizes[turn % EraSample.sizes.count]
            let cue = EraSample.cue(step.from, step.into, folk: folk, start: start, size: size)
            return try XCTUnwrap(PixelEraPlan(cue))
        }
    }

    func test還在跪拜與收尾那一刻跟跪拜畫的一樣() throws {
        for plan in try plans() {
            let kneel = plan.cue.kneel
            for index in kneel.seats.indices {
                for past in [-5, -1.5, -0.2, 0] {
                    let usual = kneel.gait(index, at: kneel.rises + past)
                    XCTAssertEqual(plan.folk(index, at: past), PixelEraFolk(gait: usual))
                }
            }
        }
    }

    func test從頭到尾不瞬移最後跟平常走路一樣() throws {
        for plan in try plans() {
            let cols = plan.cue.kneel.cue.cols
            for index in plan.dyes.indices {
                checkSmooth(plan, index, from: -1)
                let time = plan.start + plan.ends + 1
                let usual = PixelStroll.gait(index, time: time, cols: cols)
                let here = plan.folk(index, at: plan.ends + 1).gait
                XCTAssertEqual(here.col, usual.col, accuracy: 1e-4)
                XCTAssertEqual(here.move, usual.move)
            }
        }
    }

    func test走回去之前站在跪拜的位子上左右不互相穿過() throws {
        for plan in try plans() {
            let seats = plan.cue.kneel.seats
            for past in KneelSample.ticks(to: art.walkAt - 0.01, from: 0) {
                for index in seats.indices {
                    XCTAssertEqual(plan.folk(index, at: past).gait.col, seats[index].dash.into)
                }
            }
        }
    }

    func test整張圖不出畫面() throws {
        for plan in try plans() {
            let cols = plan.cue.kneel.cue.cols
            for past in stride(from: 0, through: plan.ends + 1, by: 0.05) {
                for index in plan.dyes.indices {
                    XCTAssertTrue(KneelSample.fits(plan.folk(index, at: past).gait, cols: cols))
                }
            }
        }
    }

    func test嚇一跳再等牆立起來轉正面() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        for (index, seat) in plan.cue.kneel.seats.enumerated() {
            let lifts = KneelSample.ticks(to: 1, from: 0).map { plan.folk(index, at: $0).gait.lift }
            XCTAssertEqual(lifts.max(), 2)
            XCTAssertEqual(lifts.last, 0)
            let waits = plan.folk(index, at: 1.2).gait
            XCTAssertEqual(waits.move, .stand)
            XCTAssertEqual(waits.isLeft, !seat.isLeftSide, "朝著營火")
            XCTAssertEqual(plan.folk(index, at: 2.5).gait.move, .front)
        }
    }

    func test掃到的時候閃白換衣服近的先() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        for (index, seat) in plan.cue.kneel.seats.enumerated() {
            let away = (seat.dash.into + 4 - 75).magnitude
            let time = 0.85 + 1.35 * pow(away / 300, 1 / 1.7)
            XCTAssertEqual(plan.dyes[index], time, accuracy: 1e-9)
            XCTAssertFalse(plan.folk(index, at: time - 0.01).isNew)
            XCTAssertTrue(plan.folk(index, at: time + 0.05).isFlash)
            XCTAssertTrue(plan.folk(index, at: time + 0.05).isNew)
            XCTAssertFalse(plan.folk(index, at: time + 0.1).isFlash)
        }
    }

    func test歡呼從中間往外最後一下落地了才走() throws {
        for plan in try plans() {
            for (index, seat) in plan.cue.kneel.seats.enumerated() {
                let first = 3.45 + 0.09 * Double(seat.rank)
                XCTAssertEqual(plan.folk(index, at: first - 0.01).gait.move, .front)
                XCTAssertEqual(plan.folk(index, at: first + 0.01).gait.move, .raise)
                let cheers = KneelSample.ticks(to: art.walkAt, from: first)
                    .map { plan.folk(index, at: $0).gait.lift }
                XCTAssertEqual(cheers.max(), 3)
                XCTAssertEqual(plan.folk(index, at: art.walkAt - 0.001).gait.lift, 0)
                XCTAssertEqual(plan.folk(index, at: art.walkAt + 0.001).gait.lift, 0)
            }
        }
    }

    func test又開始計時從當下的位置走回去() throws {
        for (turn, plan) in try plans().enumerated() {
            let past = [0.05, 0.3, 1.4, 3.7, 6.4][turn % 5]
            guard past < plan.ends else { continue }
            let next = try XCTUnwrap(plan.cut(at: plan.start + past))
            for index in plan.dyes.indices {
                let here = plan.folk(index, at: past).gait.col
                XCTAssertEqual(next.folk(index, at: past).gait.col, here, accuracy: 1e-4)
                checkSmooth(next, index, from: past)
            }
        }
    }

    func test有話要講的走到講話的地方收掉了就不講() throws {
        var kneel = KneelSample.cue(folk: 3)
        kneel.asker = 40
        var cue = EraSample.cue(.stone, .farming, folk: 3)
        cue.kneel = PixelKneelPlan(kneel)
        let plan = try XCTUnwrap(PixelEraPlan(cue))
        checkSmooth(plan, 0, from: 0)
        XCTAssertEqual(plan.folk(0, at: plan.ends + 1).gait, PixelGait(col: 40, move: .front))
        let next = try XCTUnwrap(plan.cut(at: plan.start + 4))
        checkSmooth(next, 0, from: 4)
        let time = plan.start + next.ends + 1
        let usual = PixelStroll.col(0, time: time, cols: 150)
        XCTAssertEqual(next.folk(0, at: next.ends + 1).gait.col, usual, accuracy: 1e-4)
    }

    private func checkSmooth(_ plan: PixelEraPlan, _ index: Int, from start: Double) {
        let most = KneelSample.most(cols: plan.cue.kneel.cue.cols)
        var before = plan.folk(index, at: start).gait.col
        for past in KneelSample.ticks(to: plan.ends + 2, from: start) {
            let here = plan.folk(index, at: past).gait.col
            XCTAssertLessThanOrEqual((here - before).magnitude, most, "\(index) \(past)")
            before = here
        }
    }
}
