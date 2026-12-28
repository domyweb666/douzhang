@testable import Douzhang
import XCTest

/// 開包的圖：字母、稀有的東西都拿得到，光芒的格子對。
final class PixelArtSackTests: XCTestCase {
    func test四個字母同寬同高只用墨色() {
        for grade in SackGrade.allCases {
            let art = PixelArtSack.letter(grade)
            XCTAssertEqual(art.width, 5)
            XCTAssertEqual(art.height, 7)
            XCTAssertEqual(Set(art.rows.map(\.count)), [5])
            XCTAssertEqual(Set(art.rows.joined()), ["k", "."])
        }
        XCTAssertEqual(Set(SackGrade.allCases.map { PixelArtSack.letter($0).rows }).count, 4)
    }

    func test稀有的東西每一樣都有自己的圖() {
        XCTAssertEqual(PixelArtSack.rares.count, SackRare.allCases.count)
        var seen: Set<[String]> = []
        for rare in SackRare.allCases {
            let art = PixelArtSack.rare(rare)
            XCTAssertLessThanOrEqual(art.width, 16)
            XCTAssertLessThanOrEqual(art.height, 12)
            seen.insert(art.rows)
        }
        XCTAssertEqual(seen.count, SackRare.allCases.count)
    }

    func test光芒不超出場景中心是最亮的() throws {
        let place = SackShowSample.place
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade)
            let rays = try XCTUnwrap(plan.rays(at: plan.reveal - 0.01))
            let grid = SackRayGrid(
                rays.look, x: 65, y: place.core, wide: place.stage.cols, tall: place.stage.rows
            )
            XCTAssertGreaterThanOrEqual(grid.left, 0)
            XCTAssertLessThanOrEqual(grid.left + grid.cols, place.stage.cols)
            XCTAssertLessThanOrEqual(grid.top + grid.rows, place.stage.rows)
            XCTAssertEqual(grid.inks.count, grid.cols * grid.rows)
            let middle = (place.core - grid.top) * grid.cols + 65 - grid.left
            XCTAssertEqual(grid.inks[middle], .core)
            XCTAssertEqual(Set(grid.inks), [.clear, .core, .light, .deep])
        }
    }

    func test亂數跟原型同一串() {
        // 原型的 rng(5) 用 node 跑出來的前三個
        let expected = [0.6897749109193683, 0.7727432732935995, 0.21976301027461886]
        var dice = SackRandom(5)
        for want in expected {
            XCTAssertEqual(dice.next(), want, accuracy: 1e-12)
        }
    }
}
