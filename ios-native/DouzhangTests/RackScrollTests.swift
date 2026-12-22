@testable import Douzhang
import XCTest

/// 月檢視捲到哪：最上面那週由每週自己回報，停好之前與換檢視拆掉時的回報都不算。
@MainActor
final class RackScrollTests: XCTestCase {
    private let today = "2026-12-20"
    private let thisWeek = "2026-12-14"

    private func settled() -> RackScroll {
        let scroll = RackScroll(todayKey: today)
        _ = scroll.settleTarget(todayKey: today)
        scroll.visibility(thisWeek, isShown: true)
        scroll.visibility("2026-12-21", isShown: true)
        scroll.follow()
        return scroll
    }

    func test停好之前不記最上面那週() {
        let scroll = RackScroll(todayKey: today)
        XCTAssertEqual(scroll.settleTarget(todayKey: today), thisWeek)
        scroll.visibility("2026-11-30", isShown: true)
        XCTAssertEqual(scroll.topWeek, thisWeek)
        scroll.visibility("2026-11-30", isShown: false)
        scroll.visibility(thisWeek, isShown: true)
        scroll.follow()
        XCTAssertEqual(scroll.topWeek, thisWeek)
    }

    func test停好之後跟著捲動換() {
        let scroll = settled()
        scroll.visibility("2026-12-07", isShown: true)
        XCTAssertEqual(scroll.topWeek, "2026-12-07")
        XCTAssertEqual(scroll.bottomWeek, "2026-12-21")
        scroll.visibility("2026-12-07", isShown: false)
        scroll.visibility(thisWeek, isShown: false)
        XCTAssertEqual(scroll.topWeek, "2026-12-21")
    }

    func test換檢視再回來停在原本那週() {
        let scroll = settled()
        scroll.leave()
        scroll.visibility(thisWeek, isShown: false)
        scroll.visibility("2026-12-21", isShown: false)
        XCTAssertEqual(scroll.settleTarget(todayKey: today), thisWeek)
    }
}
