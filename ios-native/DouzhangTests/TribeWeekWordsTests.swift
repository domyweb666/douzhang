@testable import Douzhang
import XCTest

/// 週報月報的字（字串表 W-4 到 W-13）：計數是 0 的不寫、不接結論、不催。
final class TribeWeekWordsTests: XCTestCase {
    private func say(_ found: WeekFinding) -> String {
        WordsWeek.finding(found) { _ in "寫稿" }
    }

    private func length(_ outcome: LengthOutcome) -> WeekFinding {
        .length(WeekLength(typeId: "t1", len: 45, outcome: outcome))
    }

    func test長度那一則() {
        let outcome = LengthOutcome(onBell: 9, flowed: 2, doneEarly: 1, voidMinutes: [12, 18])
        XCTAssertEqual(
            say(length(outcome)),
            "寫稿 45 分，最近 14 趟：響了就收 9、延長 2、提早做完 1、作廢 2。"
        )
        XCTAssertEqual(
            say(length(LengthOutcome(flowed: 5))),
            "寫稿 45 分，最近 5 趟：延長 5。"
        )
        XCTAssertEqual(
            say(length(LengthOutcome(onBell: 6))),
            "寫稿 45 分，最近 6 趟都是響了就收。"
        )
    }

    func test時段那一則() {
        let found = WeekFinding.parts(
            WeekPart(part: .afternoon, kept: 14),
            WeekPart(part: .night, kept: 6, voided: 5)
        )
        XCTAssertEqual(say(found), "下午 14 趟：收下 14。深夜 11 趟：收下 6、作廢 5。")
    }

    func test作廢停在哪那一則() {
        XCTAssertEqual(
            say(.voids(WeekVoids(early: 4, middle: 0, late: 2))),
            "最近作廢 6 趟：前段 4、後段 2。"
        )
    }

    func test不是今年的多寫年份() {
        XCTAssertEqual(WordsWeek.week("2026-12-28", todayKey: "2026-12-30"), "12月28日 那週")
        XCTAssertEqual(
            WordsWeek.week("2026-12-28", todayKey: "2027-01-05"), "2026年12月28日 那週"
        )
    }

    func test其他的句子() {
        XCTAssertEqual(WordsWeek.offer(isTribeOn: true), "一則觀察、那週部落長了什麼")
        XCTAssertEqual(WordsWeek.offer(isTribeOn: false), "一則觀察、以前的每一週")
        XCTAssertEqual(WordsWeek.moreDeeds(2), "還有 2 樣")
        XCTAssertEqual(WordsWeek.lastMonth("2026-11-01"), "上個月　11 月")
    }
}
