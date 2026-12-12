@testable import Douzhang
import XCTest

/// 成就的進度環與設定頁那一排：數到多少跟 earned 看同一份紀錄，沒數到不畫環。
final class AchievementCountTests: XCTestCase {
    private let base = Moment.local(2026, 11, 1, 9)

    private func bean(_ len: Double = 25, typeId: String = "t1") -> Bean {
        Bean(
            keptAt: base + len * Moment.minute,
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

    private func item(_ id: String) throws -> VeggieAchievement {
        try XCTUnwrap(TomatoAchievements.all.first { $0.id == id })
    }

    func test沒有番茄全是零也不畫環() throws {
        let counts = TomatoAchievements.counts(Store.blank())
        XCTAssertEqual(counts["beans10"], AchievementCount(value: 0, goal: Params.Achieve.basket))
        let ring = try TomatoAchievements.ringPercent(item("beans10"), got: false, counts: counts)
        XCTAssertNil(ring)
    }

    func test三顆是一小籃的三成() throws {
        let three = state(["2026-11-01": [bean(), bean(), bean()]])
        let counts = TomatoAchievements.counts(three)
        XCTAssertEqual(counts["beans10"]?.value, 3)
        XCTAssertEqual(counts["day4"]?.value, 3)
        XCTAssertEqual(
            try TomatoAchievements.ringPercent(item("beans10"), got: false, counts: counts), 30
        )
        XCTAssertEqual(counts["minutes1000"]?.value, 75)
    }

    func test百分比四捨五入有數到最少一最多九十九() {
        XCTAssertEqual(AchievementCount(value: 1, goal: 300).percent, 1)
        XCTAssertEqual(AchievementCount(value: 299, goal: 300).percent, 99)
        XCTAssertEqual(AchievementCount(value: 1, goal: 8).percent, 13)
        XCTAssertEqual(AchievementCount(value: 0, goal: 8).percent, 0)
    }

    func test拿到的和不是累積型的不畫環() throws {
        let counts = TomatoAchievements.counts(state(["2026-11-01": [bean()]]))
        XCTAssertNil(try TomatoAchievements.ringPercent(item("beans10"), got: true, counts: counts))
        XCTAssertNil(try TomatoAchievements.ringPercent(item("flow"), got: false, counts: counts))
        XCTAssertNil(try TomatoAchievements.ringPercent(item("done"), got: false, counts: counts))
    }

    func test一百小時用小時數() {
        let long = Array(repeating: bean(60), count: 3)
        let counts = TomatoAchievements.counts(state(["2026-11-01": long]))
        XCTAssertEqual(counts["minutes6000"], AchievementCount(value: 3, goal: 100))
    }

    /// 數到門檻的那一刻，earned 也剛好有它：兩邊看的是同一份
    func test數滿的時候剛好拿到() {
        let tags = ["t1", "t2", "t3"]
        var days: [String: [Bean]] = [:]
        for index in 0 ..< Params.Achieve.days {
            let key = String(format: "2026-10-%02d", index * 2 + 1)
            days[key] = (0 ..< Params.Achieve.round).map { bean(typeId: tags[$0 % tags.count]) }
        }
        let filled = state(days)
        let counts = TomatoAchievements.counts(filled)
        let earned = TomatoAchievements.earned(filled)
        for (id, count) in counts {
            XCTAssertEqual(count.value >= count.goal, earned.contains(id), id)
        }
    }

    func test那一排新的在前再來最近拿到再來快拿到() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let unlocked: [String: Date] = [
            "beans1": now.addingTimeInterval(-300),
            "flow": now.addingTimeInterval(-200),
            "clue": now.addingTimeInterval(-100),
            "thought": now.addingTimeInterval(-50),
            "ping": now,
        ]
        let counts = TomatoAchievements.counts(
            state(["2026-11-01": [bean(), bean(), bean(), bean(typeId: "t2")]])
        )
        let strip = TomatoAchievements.strip(unlocked: unlocked, fresh: ["ping"], counts: counts)
        let ids = strip.map(\.id)
        XCTAssertEqual(Array(ids.prefix(4)), ["ping", "thought", "clue", "flow"])
        // 快拿到：一輪 4／4 已滿算拿到不在這裡；三種番茄 2／3、滿滿一天 4／8、一小籃 4／10
        XCTAssertEqual(Array(ids.suffix(3)), ["tags3", "day8", "beans10"])
    }
}
