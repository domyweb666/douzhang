@testable import Douzhang
import XCTest

/// 行囊推進哪一頁（PackRoute）：停在行囊時留著，換到別的地方就退回第一層。
@MainActor
final class PackRouteTests: XCTestCase {
    func test一開始沒有推進任何一頁() {
        let route = PackRoute()
        XCTAssertFalse(route.pushed)
        XCTAssertFalse(route.supportOpen)
        XCTAssertFalse(route.guideOpen)
        XCTAssertFalse(route.newsOpen)
    }

    func test停在行囊時推進去的那頁留著() {
        let route = PackRoute()
        route.pushed = true
        route.supportOpen = true
        route.guideOpen = true
        route.newsOpen = true
        route.moved(to: .pack)
        XCTAssertTrue(route.pushed)
        XCTAssertTrue(route.supportOpen)
        XCTAssertTrue(route.guideOpen)
        XCTAssertTrue(route.newsOpen)
    }

    func test換到別的地方就退回第一層() {
        for page in [Page.home, .store, .diary] {
            let route = PackRoute()
            route.pushed = true
            route.supportOpen = true
            route.guideOpen = true
            route.newsOpen = true
            route.moved(to: page)
            XCTAssertFalse(route.pushed, "\(page)")
            XCTAssertFalse(route.supportOpen, "\(page)")
            XCTAssertFalse(route.guideOpen, "\(page)")
            XCTAssertFalse(route.newsOpen, "\(page)")
        }
    }
}
