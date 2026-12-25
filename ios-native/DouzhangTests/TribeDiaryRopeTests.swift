@testable import Douzhang
import XCTest

private extension DiaryKnot {
    /// 比對用的短記號：哪一種、是哪一筆
    var mark: String {
        switch self {
        case let .trip(bean): "trip-\(bean.id)"
        case let .voided(entry): "void-\(entry.id)"
        case let .era(era, _): "era-\(era.rawValue)"
        case let .built(raise): "built-\(raise.plot)"
        case let .started(raise): "start-\(raise.plot)"
        case let .learned(key, _): key.text
        case let .sticker(names, _): "sticker-\(names.joined(separator: "+"))"
        }
    }
}

/// 日記的繩（DiaryRope）：專注、作廢與部落的事排成一天一段。2026 年 11 月的假資料。
final class TribeDiaryRopeTests: XCTestCase {
    private let third = Sample.key(3)

    private func marks(_ days: [DiaryDay]) -> [[String]] {
        days.map { $0.knots.map(\.mark) }
    }

    /// 地上蓋好的一樣：哪一刻付滿、哪一刻動工（不給就是同一刻）。
    private func done(
        _ typeId: String,
        _ tier: Int,
        at time: Millis,
        from start: Millis? = nil
    ) -> TribePlot {
        var plot = TribeSample.plot(typeId, tier: tier)
        plot.startedAt = start ?? time
        plot.doneAt = time
        return plot
    }

    /// 還在蓋的第一棟。
    private func site(_ typeId: String, from start: Millis) -> TribePlot {
        var plot = TribeSample.plot(typeId, tier: 1, paid: 60)
        plot.startedAt = start
        return plot
    }

    func test空的資料回空陣列() {
        XCTAssertEqual(DiaryRope.days(Store.blank()), [])
        XCTAssertEqual(DiaryRope.days(Store.blank(), tribe: DiaryTribe(plots: [:])), [])
        // 搬空的格子鍵還留著，那天還是沒有事
        let hollow = SyncSample.state([third: DayRecord()])
        XCTAssertEqual(DiaryRope.days(hollow, tribe: DiaryTribe(plots: [:])), [])
    }

    func test新的那天在上同一天早的在上沒事的日子不列() {
        let early = November.bean(3, 9, 0, len: 25)
        let late = November.bean(3, 14, 0, len: 25)
        let next = November.bean(5, 8, 0, len: 25)
        let state = SyncSample.state([
            third: DayRecord(beans: [late, early]),
            Sample.key(4): DayRecord(),
            Sample.key(5): November.day(next),
        ])
        let days = DiaryRope.days(state)
        XCTAssertEqual(days.map(\.key), [Sample.key(5), third])
        XCTAssertEqual(days.map(\.id), days.map(\.key))
        XCTAssertEqual(days.map(\.knots), [[.trip(next)], [.trip(early), .trip(late)]])
        XCTAssertEqual(days.map(\.trips), [1, 2])
        XCTAssertEqual(days.map(\.isVoidOnly), [false, false])
    }

    func test作廢照時刻排進去只有作廢的那天認得出來() {
        // 作廢在 8:12，那一趟 9:25 收下
        let bean = November.bean(3, 9, 0, len: 25)
        let entry = Sample.voided(3, 8, minute: 12)
        let alone = Sample.voided(6, 10, minute: 5)
        let state = SyncSample.state([
            third: DayRecord(beans: [bean], voids: [entry]),
            Sample.key(6): DayRecord(voids: [alone]),
        ])
        let days = DiaryRope.days(state)
        XCTAssertEqual(days.map(\.knots), [[.voided(alone)], [.voided(entry), .trip(bean)]])
        XCTAssertEqual(days.map(\.voids), [1, 1])
        XCTAssertEqual(days.map(\.isVoidOnly), [true, false])
    }

    func test蓋好的只寫蓋好還在蓋的寫動工() {
        // 1 號 8 點到 13 點一趟
        let state = TribeSample.daily(1, len: 300)
        let evening = Moment.local(2026, 11, 1, 20)
        let dawn = Moment.local(2026, 11, 2, 7)
        let morning = Moment.local(2026, 11, 2, 9)
        var plots = [0: done("t1", 1, at: morning, from: evening), 3: site("t2", from: dawn)]
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: plots))
        XCTAssertEqual(days.map(\.key), [Sample.key(2), Sample.key(1)])
        // 蓋好的那一棟是 1 號晚上動工的，那一條不列
        XCTAssertEqual(marks(days), [["start-3", "built-0"], ["trip-"]])
        guard case let .started(raise)? = days.first?.knots.first else {
            return XCTFail("第一條該是動工")
        }
        XCTAssertEqual(raise.time, dawn)
        XCTAssertEqual(raise.typeId, "t2")
        XCTAssertEqual(raise.god, .forge)
        XCTAssertEqual(raise.tier, 1)
        // 工地付滿了：動工那一條換成蓋好
        plots[3] = done("t2", 1, at: TribeSample.now, from: dawn)
        let later = DiaryRope.days(state, tribe: DiaryTribe(plots: plots))
        XCTAssertEqual(marks(later), [["built-3"], ["built-0"], ["trip-"]])
    }

    func test學會的照時刻排換物資與不認得的鍵不列() {
        let state = TribeSample.daily(1, len: 300)
        let noon = Moment.local(2026, 11, 1, 15)
        let week = Moment.local(2026, 11, 7, 10)
        let house = TreeSample.key("t2", .learn, 1)
        var tree = TreeSample.log([TreeSample.key("t1", .tech, 0), .join(.plow)], time: noon)
        tree.nodes[house.text] = TreeBuy(parts: [:], time: week)
        tree.nodes["future:0:t1"] = TreeBuy(parts: [:], time: week)
        tree.swaps["1"] = TreeSwap(from: "t1", into: "t2", gave: 3, got: 1)
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: [:], tree: tree))
        XCTAssertEqual(days.map(\.key), [Sample.key(7), Sample.key(1)])
        XCTAssertEqual(marks(days), [["learn:1:t2"], ["trip-", "join:plow", "tech:0:t1"]])
        XCTAssertEqual(days.first?.knots, [DiaryKnot.learned(house, time: week)])
        // 沒有專注的日子也列，但不算只有作廢
        XCTAssertEqual(days.map(\.trips), [0, 1])
        XCTAssertEqual(days.map(\.isVoidOnly), [false, false])
    }

    func test貼紙照傳進來的時刻排() {
        let date = Store.date(Moment.local(2026, 11, 3, 10))
        let time = date.timeIntervalSince1970 * Params.msPerSecond
        let tribe = DiaryTribe(plots: [:], stickers: ["first": date, "basket": date])
        let days = DiaryRope.days(Store.blank(), tribe: tribe)
        XCTAssertEqual(days.map(\.key), [third])
        XCTAssertEqual(days.first?.knots, [.sticker(["basket", "first"], time: time)])
    }

    func test貼紙中間隔著別的事就分開列() {
        let state = SyncSample.state([
            third: DayRecord(beans: [SyncSample.bean("b1", at: Moment.local(2026, 11, 3, 10))]),
        ])
        let stickers = [
            "early": Store.date(Moment.local(2026, 11, 3, 8)),
            "late": Store.date(Moment.local(2026, 11, 3, 12)),
            "later": Store.date(Moment.local(2026, 11, 3, 13)),
        ]
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: [:], stickers: stickers))
        XCTAssertEqual(marks(days), [["sticker-early", "trip-b1", "sticker-late+later"]])
    }

    func test部落關掉只剩專注與作廢() {
        // 四天各 300 分，第四趟跨進農耕
        var state = TribeSample.daily(4, len: 300)
        state.days[Sample.key(4)]?.voids = [Sample.voided(4, 15, minute: 3)]
        let time = Moment.local(2026, 11, 2, 20)
        let tribe = DiaryTribe(
            plots: [0: done("t1", 1, at: time), 1: site("t2", from: time)],
            tree: TreeSample.log([.join(.plow)], time: time),
            stickers: ["first": Store.date(time)]
        )
        let plain = DiaryRope.days(state)
        XCTAssertEqual(plain.map(\.key), [4, 3, 2, 1].map { Sample.key($0) })
        XCTAssertEqual(marks(plain), [["trip-", "void-"], ["trip-"], ["trip-"], ["trip-"]])
        let full = DiaryRope.days(state, tribe: tribe)
        XCTAssertEqual(full.map(\.key), plain.map(\.key))
        XCTAssertEqual(marks(full), [
            ["trip-", "era-1", "void-"],
            ["trip-"],
            ["trip-", "built-0", "start-1", "join:plow", "sticker-first"],
            ["trip-"],
        ])
    }

    func test新時代寫在讓它到達的那一趟那天就算收下時過了午夜() {
        // 記在開始的 3 號，收下已經是 4 號
        let long = November.bean(3, 23, 30, len: TribeRule.eraMinutes(.farming))
        XCTAssertEqual(Store.dayKey(long.keptAt), Sample.key(4))
        let state = SyncSample.state([third: November.day(long)])
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: [:]))
        XCTAssertEqual(days.map(\.key), [third])
        XCTAssertEqual(days.map(\.knots), [[.trip(long), .era(.farming, time: long.keptAt)]])
    }

    func test同一刻的幾件事先後固定() {
        let time = Moment.local(2026, 11, 3, 9)
        let beans = [SyncSample.bean("b2", at: time), SyncSample.bean("a1", at: time)]
        let voids = [SyncSample.voided("v1", at: time)]
        let state = SyncSample.state([third: DayRecord(beans: beans, voids: voids)])
        let tribe = DiaryTribe(
            plots: [5: done("t1", 0, at: time), 2: done("t2", 0, at: time)],
            tree: TreeSample.log([TreeSample.key("t1", .tech, 0), .join(.plow)], time: time),
            stickers: ["first": Store.date(time), "basket": Store.date(time)]
        )
        // 存的順序、地塊編號、樹的鍵、貼紙編號
        let order = [
            "trip-b2",
            "trip-a1",
            "void-v1",
            "built-2",
            "built-5",
            "join:plow",
            "tech:0:t1",
            "sticker-basket+first",
        ]
        for _ in 0 ..< 5 {
            XCTAssertEqual(marks(DiaryRope.days(state, tribe: tribe)), [order])
        }
    }

    func test幾千趟一天一段排得完() {
        let start = "2026-01-01"
        let first = Moment.local(2026, 1, 1, 8)
        let span = 400
        var state = Store.blank()
        for offset in 0 ..< span {
            let open = first + Double(offset) * 24 * Params.msPerHour
            // 存的順序是倒的，排出來要是早的在上
            let beans = (0 ..< 8).reversed().map { turn in
                SyncSample.bean("\(offset)-\(turn)", at: open + Double(turn) * Params.msPerHour)
            }
            state.days[DayKeys.shift(start, days: offset)] = DayRecord(beans: beans)
        }
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: [:]))
        XCTAssertEqual(days.count, span)
        XCTAssertEqual(days.first?.key, DayKeys.shift(start, days: span - 1))
        XCTAssertEqual(days.map(\.trips).reduce(0, +), span * 8)
        XCTAssertEqual(days.last?.knots.map(\.mark), (0 ..< 8).map { "trip-0-\($0)" })
    }
}
