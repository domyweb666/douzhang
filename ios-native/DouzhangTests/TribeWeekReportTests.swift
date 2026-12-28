@testable import Douzhang
import XCTest

/// 整本週報（WeekBook）：有哪幾張、每月第一張、部落那週、沒買時什麼都不外漏。
/// 第 0 週是 2026-11-02 起的那週（WeekSample）。
final class TribeWeekReportTests: XCTestCase {
    private func built(_ typeId: String, at time: Millis) -> TribePlot {
        var plot = TribeSample.plot(typeId, tier: 1)
        plot.startedAt = time
        plot.doneAt = time
        return plot
    }

    private func date(_ time: Millis) -> Date {
        Date(timeIntervalSince1970: time / Params.msPerSecond)
    }

    // MARK: 有哪幾張

    func test空的週與只有作廢的週跳過這週還沒過完不算() {
        var state = Store.blank()
        WeekSample.fill(&state, 0, 0, kept: 2)
        WeekSample.fill(&state, 1, 0, kept: 0, voided: 3)
        WeekSample.fill(&state, 3, 6, kept: 1)
        WeekSample.fill(&state, 4, 0, kept: 5)
        let book = WeekSample.book(state, today: WeekSample.key(4, 2))
        XCTAssertEqual(book.weeks, [WeekSample.key(3), WeekSample.key(0)])
        XCTAssertNil(book.report(WeekSample.key(1)))
        XCTAssertNil(book.report(WeekSample.key(4)))
    }

    func test事實跟倉庫的神諭同一份() {
        let state = WeekSample.steady(0 ..< 3)
        let now = WeekSample.time(3, 1, 9)
        let book = WeekSample.book(state, today: Store.dayKey(now))
        XCTAssertNotNil(Tribe.oracle(state, now: now))
        XCTAssertEqual(book.report(WeekSample.key(2))?.facts, Tribe.oracle(state, now: now))
        XCTAssertEqual(book.report(WeekSample.key(0))?.facts.weekKey, "2026-11-02")
        XCTAssertEqual(book.report(WeekSample.key(0))?.facts.minutes, 125)
    }

    func test跨年的那週是一張() {
        var state = Store.blank()
        // 第 8 週是 12 月 28 日到 1 月 3 日
        WeekSample.fill(&state, 8, 0, kept: 1)
        WeekSample.fill(&state, 8, 6, kept: 2)
        let book = WeekSample.book(state, today: "2027-01-04")
        XCTAssertEqual(book.weeks, ["2026-12-28"])
        let page = book.report("2026-12-28")
        XCTAssertEqual(page?.facts.minutes, 75)
        // 1 月 4 日出的：講 12 月，只算 12 月那一趟
        XCTAssertEqual(page?.extra?.month?.key, "2026-12-01")
        XCTAssertEqual(page?.extra?.month?.sum.trips, 1)
    }

    // MARK: 每月第一張

    private func months(_ state: AppState, _ weeks: Range<Int>) -> [String?] {
        let book = WeekSample.book(state, today: WeekSample.key(weeks.upperBound, 1))
        return weeks.map { book.report(WeekSample.key($0))?.extra?.month?.key }
    }

    func test每個月第一張才有上個月() {
        // 出刊日是 11/9、16、23、30、12/7、14、21、28、1/4、11
        var wanted = [String?](repeating: nil, count: 10)
        wanted[4] = "2026-11-01"
        wanted[8] = "2026-12-01"
        XCTAssertEqual(months(WeekSample.steady(0 ..< 10), 0 ..< 10), wanted)
    }

    func test月初那週沒有紀錄就由那個月第一張有的來講() {
        var state = WeekSample.steady(0 ..< 7)
        for weekday in 0 ..< 5 {
            state.days[WeekSample.key(4, weekday)] = nil
        }
        XCTAssertEqual(months(state, 0 ..< 7), [nil, nil, nil, nil, nil, "2026-11-01", nil])
    }

    func test上個月一趟都沒有就沒有那一段() {
        // 11 月只有作廢，12 月第二週才開始收
        var state = WeekSample.steady(5 ..< 7)
        WeekSample.fill(&state, 0, 0, kept: 0, voided: 2)
        XCTAssertEqual(months(state, 5 ..< 7), [nil, nil])
    }

    func test上個月的月曆只看不點也沒有今天() throws {
        let state = WeekSample.steady(0 ..< 5)
        let book = WeekSample.book(state, today: WeekSample.key(5))
        let month = try XCTUnwrap(book.report(WeekSample.key(4))?.extra?.month)
        let cells = month.grid.flatMap { $0 }
        XCTAssertEqual(month.grid.count, 6)
        XCTAssertFalse(cells.contains { $0.hasKnots || $0.isToday })
        XCTAssertEqual(cells.first { $0.key == WeekSample.key(0) }?.trips, 1)
        XCTAssertEqual(month.sum.trips, Stats.stats(
            state, keys: Stats.rangeDays(.month, selected: "2026-11-15")
        ).beans)
    }

    // MARK: 部落那週

    func test部落那週照蓋好學會貼紙最多三條() {
        let state = WeekSample.steady(0 ..< 2)
        let tribe = DiaryTribe(
            plots: [
                0: built("t1", at: WeekSample.time(1, 5, 9)),
                1: built("t2", at: WeekSample.time(0, 5, 9)),
            ],
            tree: TreeLog(nodes: [
                "tech:0:t1": TreeBuy(parts: ["t1": 40], time: WeekSample.time(1, 1, 9)),
                "rite:0:t1": TreeBuy(parts: ["t1": 30], time: WeekSample.time(1, 2, 9)),
            ]),
            stickers: [
                "one": date(WeekSample.time(1, 0, 9)), "two": date(WeekSample.time(1, 0, 10)),
            ]
        )
        let book = WeekSample.book(state, today: WeekSample.key(2), tribe: tribe)
        let extra = book.report(WeekSample.key(1))?.extra
        XCTAssertEqual(extra?.moreDeeds, 2)
        XCTAssertEqual(extra?.deeds.count, 3)
        guard case let .built(raise) = extra?.deeds.first else {
            return XCTFail("第一條要是蓋好的")
        }
        XCTAssertEqual(raise.typeId, "t1")
        XCTAssertEqual(
            extra?.deeds.dropFirst().map { $0 },
            ["tech:0:t1", "rite:0:t1"]
                .compactMap { TreeKey($0) }.map { WeekDeed.learned($0) }
        )
        let before = book.report(WeekSample.key(0))?.extra
        XCTAssertEqual(before?.deeds.count, 1)
        XCTAssertEqual(before?.moreDeeds, 0)
    }

    func test部落關掉沒有部落的事其他照舊() {
        let state = WeekSample.steady(0 ..< 5)
        let book = WeekSample.book(state, today: WeekSample.key(5))
        let extra = book.report(WeekSample.key(4))?.extra
        XCTAssertEqual(extra?.deeds, [])
        XCTAssertEqual(extra?.month?.sum.built, [])
        XCTAssertEqual(extra?.note, WeekNotes.all(state)[WeekSample.key(4)])
    }

    // MARK: 沒買

    func test沒買只有上週的事實後面的段都拿不到() {
        let state = WeekSample.steady(0 ..< 5)
        let tribe = DiaryTribe(plots: [0: built("t1", at: WeekSample.time(4, 5, 9))])
        let book = WeekSample.book(
            state, today: WeekSample.key(5), tribe: tribe, isFull: false
        )
        XCTAssertEqual(book.weeks, [WeekSample.key(4)])
        let page = book.report(WeekSample.key(4))
        XCTAssertNotNil(page)
        XCTAssertNil(page?.extra)
        for week in 0 ..< 4 {
            XCTAssertNil(book.report(WeekSample.key(week)))
        }
        // 事實跟買了的一樣，不是另一份
        let paid = WeekSample.book(state, today: WeekSample.key(5), tribe: tribe)
        XCTAssertEqual(paid.report(WeekSample.key(4))?.facts, page?.facts)
    }

    func test沒買又上週沒有紀錄就一張都沒有() {
        let state = WeekSample.steady(0 ..< 2)
        let book = WeekSample.book(state, today: WeekSample.key(4), isFull: false)
        XCTAssertEqual(book.weeks, [])
    }

    // MARK: 一年份

    func test一年五千趟算得夠快() {
        var state = Store.blank()
        for week in 0 ..< 52 {
            for weekday in 0 ..< 7 {
                WeekSample.fill(&state, week, weekday, kept: 12, voided: 2)
            }
        }
        let clock = ContinuousClock()
        // 機器忙的時候會抖，取最快的一次
        let times = (0 ..< 3).map { _ in
            clock.measure {
                let book = WeekSample.book(state, today: WeekSample.key(52))
                XCTAssertEqual(book.weeks.compactMap { book.report($0) }.count, 52)
            }
        }
        // 開發版沒有最佳化，機器也慢；這裡擋的是「忘了只算一次」那種慢法
        XCTAssertLessThan(times.min() ?? .seconds(9), .seconds(1))
    }
}
