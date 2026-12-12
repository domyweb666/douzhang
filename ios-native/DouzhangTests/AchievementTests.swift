@testable import Douzhang
import XCTest

/// 成就：從紀錄算拿到哪些（只數做了的，不數連續），成就本第一次只記不跳、之後新的才跳。
@MainActor
final class AchievementTests: XCTestCase {
    private let base = Moment.local(2026, 11, 1, 9)
    private let minute = Moment.minute

    private func bean(_ len: Double = 25, typeId: String = "t1") -> Bean {
        Bean(
            keptAt: base + len * minute,
            typeId: typeId,
            len: len,
            clue: "",
            notes: [],
            pings: [],
            flow: 0
        )
    }

    private func state(_ days: [String: [Bean]]) -> AppState {
        var state = Store.blank()
        for (key, beans) in days {
            state.days[key] = DayRecord(beans: beans)
        }
        return state
    }

    func test沒有番茄什麼都沒拿到() {
        XCTAssertTrue(TomatoAchievements.earned(Store.blank()).isEmpty)
    }

    func test一天四顆拿到第一顆與一輪() {
        let four = Array(repeating: bean(), count: Params.Achieve.round)
        let got = TomatoAchievements.earned(state(["2026-11-01": four]))
        XCTAssertTrue(got.contains("beans1"))
        XCTAssertTrue(got.contains("day4"))
        XCTAssertFalse(got.contains("day8"))
        XCTAssertFalse(got.contains("beans10"))
    }

    func test番茄日不用連續() {
        var days: [String: [Bean]] = [:]
        for index in 0 ..< Params.Achieve.days {
            // 隔天才做一次：中間斷掉照樣算
            days[String(format: "2026-10-%02d", index * 2 + 1)] = [bean()]
        }
        XCTAssertTrue(TomatoAchievements.earned(state(days)).contains("days10"))
    }

    func test長的一顆延長與筆記各自算() {
        var long = bean(50)
        long.flow = 5
        long.clue = "寫完了"
        long.notes = ["買牛奶"]
        let got = TomatoAchievements.earned(state(["2026-11-01": [long]]))
        XCTAssertTrue(got.isSuperset(of: ["long50", "flow", "clue", "thought"]))
        XCTAssertFalse(got.contains("ping"))
    }

    func test第一次同步只記不跳之後新的才跳() {
        let book = TomatoAchievements.book(defaults: nil)
        book.sync(earned: ["beans1"])
        XCTAssertTrue(book.isUnlocked("beans1"))
        XCTAssertNil(book.banner)
        book.sync(earned: ["beans1", "day4"])
        XCTAssertEqual(book.banner?.id, "day4")
        book.dismissBanner()
        XCTAssertNil(book.banner)
    }

    func test拿到的不會拿走匯入時只記不跳() {
        let book = TomatoAchievements.book(defaults: nil)
        book.sync(earned: [])
        book.sync(earned: ["beans1"])
        book.sync(earned: [])
        XCTAssertTrue(book.isUnlocked("beans1"))
        book.dismissBanner()
        book.sync(earned: ["beans10"], quiet: true)
        XCTAssertTrue(book.isUnlocked("beans10"))
        XCTAssertNil(book.banner)
        book.reset()
        XCTAssertEqual(book.count, 0)
    }

    func test每個成就都有字與圖示代號不重複() {
        let all = TomatoAchievements.all
        XCTAssertEqual(Set(all.map(\.id)).count, all.count)
        for item in all {
            XCTAssertFalse(item.title.isEmpty || item.detail.isEmpty || item.icon.isEmpty)
        }
    }
}
