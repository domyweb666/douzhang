@testable import Douzhang
import XCTest

/// 收到拜的訊號要不要播：首頁的場景四態共用一個，看過的那一次不能再播。
final class PixelRiteCueTests: XCTestCase {
    private func begins(_ seq: Int, after old: Int?, hold: Bool = false, skips: Bool) -> Bool {
        let worship = PixelWorship(plot: 8, full: true, seq: seq, hold: hold)
        return PixelFolk.begins(worship, after: old, isSkipped: skips)
    }

    func test新的一次才播一出現就帶著的不播() {
        XCTAssertTrue(begins(1, after: nil, skips: false))
        XCTAssertTrue(begins(3, after: 2, skips: false))
        XCTAssertFalse(begins(3, after: 3, skips: false))
        XCTAssertTrue(begins(3, after: 3, hold: true, skips: false))
    }

    func test場景不演的時候來的那一次不播() {
        XCTAssertFalse(begins(1, after: nil, skips: true))
        XCTAssertFalse(begins(3, after: 2, skips: true))
        XCTAssertFalse(begins(3, after: 3, hold: true, skips: true))
    }
}
