@testable import Douzhang
import XCTest

/// 還在半空中的那幾份是哪一種：先落地的是排前面的，所以從後面算起。
@MainActor
final class TribeOwingTests: XCTestCase {
    func test半空中的從後面那種算起加起來就是還沒落地的() {
        let parts = [
            GroveShare(goods: .wood, amount: 15),
            GroveShare(goods: .stone, amount: 10),
            GroveShare(goods: .wood, amount: 5),
        ]
        for left in 0 ... 30 {
            let owing = TribeOwing(parts: parts, left: left)
            XCTAssertEqual(TribeGoods.allCases.reduce(0) { $0 + owing.left($1) }, left)
        }
        let owing = TribeOwing(parts: parts, left: 12)
        XCTAssertEqual(owing.left(.wood), 5)
        XCTAssertEqual(owing.left(.stone), 7)
        XCTAssertEqual(owing.left(.clay), 0)
    }
}
