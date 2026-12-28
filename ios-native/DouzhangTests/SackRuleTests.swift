@testable import Douzhang
import XCTest

/// 開包的查表、保底、多帶幾份、輪著閃哪幾樣（規格 8.1 第 2、3、4、6、13 條）。
final class SackRuleTests: XCTestCase {
    func test表跟著趟長只會變好() {
        XCTAssertEqual(SackRule.steps.count, SackRule.odds.count)
        XCTAssertEqual(SackRule.rates.count, SackGrade.allCases.count)
        XCTAssertEqual(SackRule.steps.first, SackRule.minMinutes)
        XCTAssertEqual(SackRule.minMinutes, TreeRule.bonusMinutes)
        for roll in 0 ..< SackRule.dice {
            let grades = SackRule.steps.compactMap { SackRule.grade(minutes: $0, roll: roll) }
            XCTAssertEqual(grades.count, SackRule.steps.count)
            XCTAssertEqual(grades, grades.sorted(), "骰子 \(roll)")
        }
    }

    func test各級的格數就是表上的數() {
        for (minutes, odds) in zip(SackRule.steps, SackRule.odds) {
            var counts: [SackGrade: Int] = [:]
            for roll in 0 ..< SackRule.dice {
                guard let grade = SackRule.grade(minutes: minutes, roll: roll) else { continue }
                counts[grade, default: 0] += 1
            }
            XCTAssertEqual([counts[.s], counts[.a], counts[.b]], odds, "\(minutes) 分")
            XCTAssertEqual(counts[.c], SackRule.dice - odds.reduce(0, +), "\(minutes) 分")
        }
    }

    func test不到十分沒有包剛好滿的落在自己那一列() {
        XCTAssertNil(SackRule.grade(minutes: 9.99, roll: 0))
        XCTAssertNil(SackRule.grade(minutes: 0, roll: 0))
        XCTAssertNil(SackRule.grade(minutes: -25, roll: 0))
        XCTAssertNil(SackRule.grade(minutes: .nan, roll: 0))
        // S 的最後一格：這一列是 S，前一列已經不是
        for (row, minutes) in SackRule.steps.enumerated() {
            let last = SackRule.odds[row][0] - 1
            XCTAssertEqual(SackRule.grade(minutes: minutes, roll: last), .s)
            guard row > 0 else { continue }
            XCTAssertEqual(SackRule.grade(minutes: minutes - 0.1, roll: last), .a)
        }
        // 24.9 分落在 15 那一列
        XCTAssertEqual(SackRule.grade(minutes: 24.9, roll: 199), .s)
        XCTAssertEqual(SackRule.grade(minutes: 24.9, roll: 200), .a)
        XCTAssertEqual(SackRule.grade(minutes: 600, roll: 499), .s)
    }

    func test保底只看查表的結果() {
        for answer in SackAnswers.streaks {
            var streak = SackStreak()
            let done = SackSample.grades(answer.raw).map { streak.settle($0) }
            XCTAssertEqual(SackSample.text(done), answer.done, answer.raw)
        }
    }

    func test多帶的無條件進位() {
        for answer in SackAnswers.extras {
            let more = SackGrade.allCases.map { SackRule.extra(base: answer.base, grade: $0) }
            XCTAssertEqual(more, answer.more, "\(answer.base) 份")
        }
        XCTAssertEqual(SackRule.extra(base: 0, grade: .s), 0)
        XCTAssertEqual(SackRule.extra(base: -5, grade: .s), 0)
    }

    func test輪著閃的是要給的與接下來兩樣() {
        XCTAssertEqual(SackRare.allCases.count, 24)
        XCTAssertEqual(SackRule.teases(.berries), [.berries, .dog, .blueStone])
        // 剩兩樣沒拿就輪兩樣；只剩一樣不輪
        XCTAssertEqual(SackRule.teases(.riverFlag), [.riverFlag, .mountainFlag])
        XCTAssertEqual(SackRule.teases(.mountainFlag), [])
        for rare in SackRare.allCases {
            let teases = SackRule.teases(rare)
            XCTAssertEqual(Set(teases).count, teases.count, rare.rawValue)
        }
    }
}
