@testable import Douzhang
import XCTest

/// 小本子動過的地碰到別台留著的舊檔：搬過去的不會被壓掉，拆掉、搬走、換掉的不會復活。
@MainActor
final class TribeBookStaleTests: XCTestCase {
    private let now = TribeSample.now
    /// 石頭 60、木材 40（剛好蓋第一棟）、顏料 50（夠一個小東西）
    private let state = TribeSample.have(["t2": 60, "t3": 50, "t4": 40])
    private let house = TribeSample.offer("t2", tier: 1)

    private var small: TribePlot {
        TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: now, doneAt: now)
    }

    private func book() -> TribeBook {
        TribeBook(folder: nil, defaults: nil)
    }

    /// 這支手機的時鐘比較慢：搬過去的那一塊也要比搬走前的晚，別台留著的舊檔才壓不掉它。
    func test時鐘慢的手機搬家搬過去的時刻比原地的晚() throws {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        let stale = first.sheet
        _ = try first.move(from: 3, to: 9, state: state, now: now - Moment.minute).get()
        XCTAssertEqual(first.marks, [3: now + 1, 9: now + 1])
        let other = TribeJoin.merged(stale, [TribeSheet(plots: first.plots, marks: [9: now + 1])])
        XCTAssertEqual(TribeJoin.merged(first.sheet, [other]).plots.keys.sorted(), [9])
    }

    /// 拆掉、搬走、換掉都比原本的晚至少 1 毫秒（時鐘慢也一樣）：拿到舊檔不會復活。
    func test拆掉搬走換掉的碰到舊檔不會復活() throws {
        for time in [now, now - Moment.minute] {
            let first = book()
            first.adopt(TribeSheet(plots: [7: small], marks: [7: now]))
            let stale = first.sheet
            _ = try first.move(from: 7, to: 9, state: state, now: time).get()
            first.take([stale])
            XCTAssertEqual(first.plots.keys.sorted(), [9])
            let moved = first.sheet
            _ = try first.clear(at: 9, state: state, now: time).get()
            first.take([stale, moved])
            XCTAssertTrue(first.plots.isEmpty)
            XCTAssertTrue(TribeJoin.merged(stale, [moved, first.sheet]).plots.isEmpty)
            var before = first.sheet
            before.plots[7] = small
            before.marks[7] = now + 9
            first.adopt(before)
            first.hold(TribeSheet(plots: [2: small]))
            first.adoptHeld(now: time)
            first.take([before, stale, moved])
            XCTAssertEqual(first.plots.keys.sorted(), [2])
            first.reset()
        }
    }
}
