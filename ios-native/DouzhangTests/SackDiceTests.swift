@testable import Douzhang
import XCTest

/// 骰子跟 sim_sack.py 對答案（規格 8.1 第 1 條）。
final class SackDiceTests: XCTestCase {
    func test骰子跟試算的答案一樣() {
        for answer in SackAnswers.dice {
            let roll = SackDice.roll(answer.key)
            XCTAssertEqual(roll, answer.roll, answer.key)
            let grades = SackAnswers.lengths.map { SackRule.grade(minutes: $0, roll: roll) }
            XCTAssertEqual(SackSample.text(grades), answer.grades, answer.key)
        }
    }

    func test相近的編號擲得開() {
        // 每半小時整開一趟：兩萬趟落在二十等分，每一份都在平均的一成以內
        var bins = Array(repeating: 0, count: 20)
        for index in 0 ..< 20000 {
            let key = Store.recordId(1_798_300_800_000 + Double(index) * 30 * Moment.minute)
            bins[SackDice.roll(key) * bins.count / SackRule.dice] += 1
        }
        XCTAssertGreaterThan(bins.min() ?? 0, 900)
        XCTAssertLessThan(bins.max() ?? 0, 1100)
    }
}
