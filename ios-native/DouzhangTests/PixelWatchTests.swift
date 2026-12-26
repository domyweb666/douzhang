@testable import Douzhang
import XCTest

/// 按開始時村民停下來看日出：什麼時候停、朝哪邊、走回去不瞬移。
final class PixelWatchTests: XCTestCase {
    private typealias Art = Tokens.Sunup

    /// 畫面真的畫的那一格：沒有在看就是平常走
    private func shown(_ plan: PixelWatchPlan, _ index: Int, at past: Double) -> PixelGait {
        let time = plan.start + past
        return plan.gait(index, time: time)
            ?? PixelStroll.gait(index, time: time, cols: plan.cols)
    }

    func test一個晚一個停下來面向左邊看完才走() throws {
        let plan = PixelWatchPlan(start: 1000, folk: 8, cols: 150)
        for index in 0 ..< 8 {
            let stops = Art.lookWait + Double(index) * Art.lookGap
            let quits = Art.quitWait + Double(index) * Art.quitGap
            XCTAssertNil(plan.gait(index, time: 1000 + stops - 0.01))
            let first = try XCTUnwrap(plan.gait(index, time: 1000 + stops + 0.01))
            let last = try XCTUnwrap(plan.gait(index, time: 1000 + quits - 0.01))
            XCTAssertEqual(first, last)
            XCTAssertEqual(first.move, .stand)
            XCTAssertTrue(first.isLeft)
        }
    }

    func test從停下到走回去每一格都不瞬移() {
        for start in KneelSample.starts {
            for cols in [125, 150, 180] {
                let plan = PixelWatchPlan(start: start, folk: 8, cols: cols)
                XCTAssertLessThan(plan.ends, 20)
                for index in 0 ..< 8 {
                    var before = shown(plan, index, at: 0).col
                    for past in KneelSample.ticks(to: plan.ends + 0.5, from: 0) {
                        let now = shown(plan, index, at: past).col
                        XCTAssertLessThan(abs(now - before), 1, "\(start) \(cols) \(index) \(past)")
                        before = now
                    }
                }
            }
        }
    }

    func test演完之後每個人都照平常走() {
        let plan = PixelWatchPlan(start: 1000, folk: 8, cols: 150)
        for index in 0 ..< 8 {
            for past in [plan.ends, plan.ends + 1, plan.ends + 60, 9000] {
                XCTAssertNil(plan.gait(index, time: 1000 + past), "\(index) \(past)")
            }
        }
    }

    func test剛講完話的不看沒有人就馬上演完() {
        let plan = PixelWatchPlan(start: 1000, folk: 3, cols: 150, skipped: 0)
        XCTAssertNil(plan.gait(0, time: 1001))
        XCTAssertNotNil(plan.gait(1, time: 1001))
        XCTAssertNil(plan.gait(3, time: 1001))
        XCTAssertEqual(PixelWatchPlan(start: 1000, folk: 0, cols: 150).ends, 0)
        XCTAssertEqual(PixelWatchPlan(start: 1000, folk: 1, cols: 150, skipped: 0).ends, 0)
    }

    func test定格與壞掉的時刻() {
        var plan = PixelWatchPlan(start: 1000, folk: 8, cols: 150)
        XCTAssertNil(plan.gait(0, time: .nan))
        XCTAssertNil(plan.gait(0, time: 5))
        plan.hold = PixelSunupMoment.rise.past
        let posed = plan.gait(0, time: 1000)
        XCTAssertNotNil(posed)
        XCTAssertEqual(posed, plan.gait(0, time: 5000))
    }
}
