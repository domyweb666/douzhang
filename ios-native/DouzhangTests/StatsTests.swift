@testable import Douzhang
import XCTest

/// 分析：總分鐘、顆數、各標籤。翻自 Expo 版 calendar.test.js 的「分析」。
final class StatsTests: XCTestCase {
    private let key = "2026-11-17"

    private func sample() -> AppState {
        var state = Store.blank()
        state.days["2026-11-16"] = November.day(
            November.bean(16, 9, 0, len: 25),
            November.bean(16, 10, 0, len: 50, typeId: "t2")
        )
        state.days["2026-11-17"] = November.day(
            November.bean(17, 9, 0, len: 25, flow: 15),
            November.bean(17, 11, 0, len: 30, typeId: "t3")
        )
        return state
    }

    private func week() -> StatsResult {
        Stats.stats(sample(), keys: Stats.rangeDays(.week, selected: key))
    }

    func test一段包含哪幾天日一天週七天月整個月() {
        XCTAssertEqual(Stats.rangeDays(.day, selected: key), [key])
        XCTAssertEqual(Stats.rangeDays(.week, selected: key).count, 7)
        let month = Stats.rangeDays(.month, selected: key)
        XCTAssertEqual(month.count, 30)
        XCTAssertEqual(month.first, "2026-11-01")
        XCTAssertEqual(month.last, "2026-11-30")
    }

    func test一週總分鐘含延長幾顆各標籤由多到少與占比() {
        let result = week()
        XCTAssertEqual(result.minutes, 25 + 50 + 40 + 30)
        XCTAssertEqual(result.beans, 4)
        XCTAssertEqual(result.tags.map(\.type.name), ["一般", "工作", "閱讀"])
        XCTAssertEqual(result.tags.map(\.minutes), [65, 50, 30])
        XCTAssertEqual(result.tags.map(\.beans), [2, 1, 1])
        XCTAssertEqual(result.tags.reduce(0) { $0 + $1.share }, 1, accuracy: 1e-9)
    }

    func test每天一筆沒番茄的日子是零有番茄的照設定裡的順序() {
        let result = week()
        XCTAssertEqual(result.days.map(\.minutes), [75, 70, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.days[1].parts.map(\.type.id), ["t1", "t3"])
        XCTAssertEqual(result.days[1].parts.map(\.minutes), [40, 30])
        XCTAssertTrue(result.days[2].parts.isEmpty)
    }

    func test標籤被刪掉的舊番茄不併進第一個標籤() {
        var gone = Store.blank()
        gone.days[key] = November.day(November.bean(17, 9, 0, len: 25, typeId: "deleted"))
        XCTAssertEqual(Stats.stats(gone, keys: [key]).tags.first?.type.id, Machine.goneTypeId)
    }

    func test整段都沒番茄時全部是零不會除以零() {
        let none = Stats.stats(Store.blank(), keys: Stats.rangeDays(.week, selected: key))
        XCTAssertEqual(none.minutes, 0)
        XCTAssertEqual(none.beans, 0)
        XCTAssertTrue(none.tags.isEmpty)
        XCTAssertTrue(none.list.isEmpty)
    }

    func test一天的清單依收下的時間排() {
        let result = Stats.stats(sample(), keys: [key])
        XCTAssertEqual(result.list.map(\.type.id), ["t1", "t3"])
    }
}
