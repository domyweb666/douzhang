@testable import Douzhang
import XCTest

/// 小旗（UI/FlagView.swift）：兩張圖的格式對、放進框裡一格是整數個像素；鎖定畫面那面不超出格子。
final class FlagTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    func test兩張圖都是方的而且用到的字都在色盤裡() {
        for (sprite, side) in [(FlagArt.small, 12), (FlagArt.large, 24)] {
            XCTAssertEqual(sprite.height, side)
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [side])
            let used = Set(sprite.rows.joined())
            XCTAssertEqual(used.subtracting(Set(art.palette.keys).union([art.clearKey])), [])
            XCTAssertTrue(used.contains(art.tagKey))
            XCTAssertTrue(used.contains(art.tagShadeKey))
        }
    }

    func test大的框才用細的那張() {
        XCTAssertEqual(FlagArt.sprite(Tokens.Shape.blockIcon), FlagArt.small)
        XCTAssertEqual(FlagArt.sprite(Tokens.Shape.colorSwatch), FlagArt.small)
        XCTAssertEqual(FlagArt.sprite(Tokens.Bell.tomato), FlagArt.large)
    }

    func test放進框裡置中不超出去() {
        for scale in [2.0, 3.0] as [CGFloat] {
            for side in [14, 16, 26, 36, 132] as [CGFloat] {
                let sprite = FlagArt.sprite(side)
                let size = CGSize(width: side, height: side)
                let spot = FlagArt.spot(sprite, size: size, displayScale: scale)
                let full = Int((side * scale).rounded())
                XCTAssertGreaterThanOrEqual(spot.unit, 1)
                XCTAssertGreaterThanOrEqual(spot.x, 0, "\(side)")
                XCTAssertGreaterThanOrEqual(spot.y, 0, "\(side)")
                XCTAssertLessThanOrEqual(spot.x + sprite.width * spot.unit, full, "\(side)")
            }
        }
    }
}
