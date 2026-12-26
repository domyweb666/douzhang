@testable import Douzhang
import XCTest

/// 正在播的那一次小拜：有沒有用跑的、幾秒演完、又開始計時從當下的位置走回去。
final class PixelBeganTests: XCTestCase {
    private func began(
        start: Double = 1000,
        target: Double = 0.4,
        cols: Int = 150,
        cheers: Bool = true,
        hold: Bool = false,
        isStill: Bool = false
    ) -> PixelBegan {
        let worship = PixelWorship(plot: 8, full: true, seq: 1, hold: hold, cheers: cheers)
        let rite = PixelRite(worship: worship, start: start, target: target)
        return PixelBegan(rite, count: 8, cols: cols, isStill: isStill)
    }

    func test拜的訊號留得比最久的那一次久() {
        var longest = 0.0
        for start in KneelSample.starts {
            for target in [0.0, 0.5, 1] {
                for cols in [120, 150, 199] {
                    longest = max(longest, began(start: start, target: target, cols: cols).ends)
                }
            }
        }
        XCTAssertGreaterThan(longest, 5)
        XCTAssertLessThan(longest, Tokens.Visit.keep, "\(longest)")
    }

    func test減少動態與舉手的定格照原本的跳起來的定格有排() {
        let still = began(isStill: true)
        XCTAssertNil(still.plan)
        XCTAssertEqual(still.ends, Tokens.TribeArt.riteStill)
        XCTAssertNil(still.cut(at: 1000.5, without: nil))
        XCTAssertNil(began(cheers: false, hold: true).plan)
        let hop = began(hold: true)
        XCTAssertEqual(hop.past(5), PixelBuildMoment.hopPast)
        XCTAssertEqual(hop.plan?.gait(hop.plan?.order.first ?? 0, at: hop.past(5)).lift, 2)
        XCTAssertNil(hop.cut(at: 1001, without: nil))
    }

    func test又開始計時從當下的位置走回去不瞬移() throws {
        for moment in stride(from: 0.0, to: 8, by: 0.37) {
            let play = began()
            let plan = try XCTUnwrap(play.plan)
            let cut = try XCTUnwrap(play.cut(at: 1000 + moment, without: nil))
            let after = try XCTUnwrap(cut.plan)
            XCTAssertTrue(cut.isCut)
            XCTAssertNotEqual(cut.mark, play.mark)
            XCTAssertNil(cut.cut(at: 1000 + moment + 0.1, without: nil))
            for index in plan.order {
                var before = plan.gait(index, at: moment).col
                for past in KneelSample.ticks(to: cut.ends + 0.5, from: moment + 0.001) {
                    let now = after.gait(index, at: past)
                    XCTAssertLessThanOrEqual(abs(now.col - before), KneelSample.most(cols: 150))
                    XCTAssertEqual(now.lift, 0)
                    before = now.col
                }
                let usual = PixelStroll.gait(index, time: 1000 + cut.ends + 0.5, cols: 150)
                XCTAssertEqual(after.gait(index, at: cut.ends + 0.5), usual)
            }
            XCTAssertTrue(after.sparks(at: moment + 1).isEmpty)
        }
    }

    func test還沒走回去又拜一次從當下的位置接著跑() throws {
        for moment in stride(from: 0.2, to: 9, by: 0.63) {
            let first = began()
            let before = try XCTUnwrap(first.plan)
            for full in [true, false] {
                let worship = PixelWorship(plot: 2, full: full, seq: 2, cheers: full)
                let rite = PixelRite(worship: worship, start: 1000 + moment, target: 0.9)
                let next = PixelBegan(rite, count: 8, cols: 150, isStill: false, after: first)
                let plan = try XCTUnwrap(next.plan)
                for index in 0 ..< 8 {
                    var last = before.gait(index, at: moment).col
                    for past in KneelSample.ticks(to: next.ends + 0.3, from: 0) {
                        let now = plan.gait(index, at: past).col
                        XCTAssertLessThanOrEqual(abs(now - last), KneelSample.most(cols: 150))
                        last = now
                    }
                }
            }
        }
    }

    func test在講話的那個不歸小拜管演完的不用收() throws {
        let play = began()
        let cut = try XCTUnwrap(play.cut(at: 1002, without: 0)?.plan)
        XCTAssertFalse(cut.order.contains(0))
        XCTAssertEqual(cut.dashes.count, cut.order.count)
        XCTAssertEqual(cut.cut?.cols.count, cut.order.count)
        XCTAssertNil(play.cut(at: 1000 + play.ends + 1, without: nil))
    }
}
