@testable import Douzhang
import XCTest

/// 以前的價錢表（舊工地、舊房子照它收與退）與折扣怎麼進位（一棵樹也用這一條）。
final class TreePriceTests: XCTestCase {
    func test價錢表每一格() {
        XCTAssertEqual(TribeRule.houseCosts, [100, 300, 600, 900, 1200])
        XCTAssertEqual(TreeRule.learnCosts, [0, 50, 80, 120, 150])
        XCTAssertEqual(TreeRule.techCosts, [40, 120, 220, 320, 400])
        XCTAssertEqual(TreeRule.riteCosts, [30, 90, 160, 240, 300])
        // 跟原型同一組
        XCTAssertEqual(TribeRule.houseCosts, TreeAnswerTable.build)
        XCTAssertEqual(TreeRule.learnCosts, TreeAnswerTable.learn)
        XCTAssertEqual(TreeRule.techCosts, TreeAnswerTable.tech)
        XCTAssertEqual(TreeRule.riteCosts, TreeAnswerTable.rite)
        XCTAssertEqual(TribeRule.smallCost, TreeAnswerTable.small)
        XCTAssertEqual(TreeRule.cutMost, TreeAnswerTable.cutMost)
        XCTAssertEqual(TribeRule.folkMax, TreeAnswerTable.folkMax)
        XCTAssertEqual(TreeRule.cost(TreeKey.join(.feast)), 200)
        XCTAssertEqual(TreeRule.cost(TreeSample.node("t1", .tech, 2)), 220)
        XCTAssertNil(TreeRule.cost(TreeSample.node("t1", .tech, 5)))
        let sides = TreeRule.learnCosts + TreeRule.techCosts + TreeRule.riteCosts
        XCTAssertEqual((TribeRule.houseCosts + sides).reduce(0, +), 5420)
        XCTAssertEqual(TreeAnswerTable.lineTotal, 5420)
    }

    func test折扣之後的房子價錢無條件進位夾在三成() {
        XCTAssertEqual(Set(TreeAnswerTable.cuts.keys), [0, 5, 10, 15, 20, 25, 30])
        for (rate, want) in TreeAnswerTable.cuts {
            let got = TribeRule.houseCosts.map { TreeRule.cut($0, by: rate) }
            XCTAssertEqual(got, want, "便宜 \(rate)%")
        }
        XCTAssertEqual(TreeRule.cut(1200, by: 45), 840)
        XCTAssertEqual(TreeRule.cut(1200, by: -10), 1200)
        // 進位：99 份便宜一成是 89.1，收 90
        XCTAssertEqual(TreeRule.cut(99, by: 10), 90)
    }
}
