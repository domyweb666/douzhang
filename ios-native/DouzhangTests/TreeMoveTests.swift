@testable import Douzhang
import XCTest

/// 刪掉標籤之後以前點過的還在；三十樣蓋好只能搬、不能拆（LL 規格 1.5）。
final class TreeRootTests: XCTestCase {
    func test刪掉的標籤節點留著開過的畫面照開份數一份不少() {
        let custom = TreeSample.custom
        var yard = TreeYardSample(["t1": 100, custom: 3000])
        yard.raise(custom, count: 5)
        yard.tree = TreeSample.log([
            TreeSample.key(custom, .tech, 1), TreeSample.key(custom, .rite, 1),
        ])
        let before = yard.shot
        TreeSample.remove(custom, from: &yard.state)
        let shot = yard.shot
        XCTAssertEqual(shot.tree.shows[.petals], [custom])
        XCTAssertEqual(shot.stocks.map(\.earned), before.stocks.map(\.earned))
        XCTAssertEqual(shot.stocks.map(\.spent), before.stocks.map(\.spent))
        XCTAssertEqual(yard.built(4)?.tier, 5)
    }

    func test搬到空地不扣物資別的地方不能搬() throws {
        var yard = TreeYardSample(["t2": 200, "t4": 90])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.start("t2", tier: 0, at: 3).get()
        let before = try XCTUnwrap(yard.plots[0])
        XCTAssertEqual(yard.move(from: 0, to: 3), .failure(.taken))
        XCTAssertEqual(yard.move(from: 1, to: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.move(from: 0, to: 12), .failure(.locked(.farming)))
        XCTAssertEqual(yard.move(from: 0, to: 36), .failure(.outOfRange))
        XCTAssertEqual(yard.move(from: -1, to: 5), .failure(.outOfRange))
        XCTAssertEqual(yard.plots[0], before)
        let done = try yard.move(from: 0, to: 5).get()
        XCTAssertEqual(done.deed, .moved)
        XCTAssertEqual(done.plot, 5)
        XCTAssertEqual(done.moved, 0)
        XCTAssertFalse(done.finished)
        XCTAssertNil(yard.plots[0])
        XCTAssertEqual(yard.plots[5], before)
        // 石斧 60＋40；它讓石堆只要 30
        XCTAssertEqual(yard.balance("t2"), 110)
        XCTAssertEqual(yard.balance("t4"), 50)
        XCTAssertEqual(yard.built(5)?.isRooted, true)
        XCTAssertEqual(yard.clear(at: 5), .failure(.rooted))
        XCTAssertEqual(try yard.move(from: 5, to: 0).get().plot, 0)
        XCTAssertEqual(try yard.clear(at: 3).get().moved, 30)
    }
}
