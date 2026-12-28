@testable import Douzhang
import XCTest

/// 週報的觀察（WeekNotes）：三則的門檻、順序、四週內不重複、斷了回來、以前的週不會變。
final class TribeWeekNotesTests: XCTestCase {
    private func kinds(_ state: AppState, _ weeks: Range<Int>) -> [String] {
        let notes = WeekNotes.all(state)
        return weeks.map { week in
            switch notes[WeekSample.key(week)] {
            case let .found(finding): "\(finding.kind)"
            case .notEnough: "notEnough"
            case .quiet: "quiet"
            case nil: "none"
            }
        }
    }

    private func trip(
        _ day: Int,
        _ part: DayPart? = nil,
        voidedAt minute: Int? = nil,
        len: Double? = 30,
        isLengthKnown: Bool = false
    ) -> WeekTrip {
        let bean = WeekSample.bean(0)
        return WeekTrip(
            day: day, start: Double(day), typeId: "t1", len: len, part: part,
            isLengthKnown: isLengthKnown,
            ending: minute.map { .voided(minute: $0) } ?? .kept(bean)
        )
    }

    /// 一個時段：前面 kept 趟收下、後面 voided 趟作廢，第一趟在第 0 天、最後一趟在第 last 天。
    private func block(_ part: DayPart, kept: Int, voided: Int, last: Int) -> [WeekTrip] {
        let total = kept + voided
        return (0 ..< total).map { index in
            // 作廢沒有原訂長度：不會順便湊出「作廢停在哪」
            trip(
                index == total - 1 ? last : 0, part,
                voidedAt: index < kept ? nil : 5, len: nil
            )
        }
    }

    private func find(_ trips: [WeekTrip]) -> [WeekFinding] {
        WeekNotes.findings(trips.stableSorted { Double($0.day) }[...])
    }

    // MARK: 順序與不重複

    func test照順序輪四週內不重複() {
        // 每週收下 5、作廢 5。第 0 週：長度、作廢都過，長度先。
        // 第 1 週：長度講過了，時段剛好 10 趟但只跨 12 天，輪到作廢。第 2 週：時段。
        // 第 3 週都講過了：整格不放。第 4 週滿四週，又是長度
        let state = WeekSample.steady(0 ..< 9)
        XCTAssertEqual(
            kinds(state, 0 ..< 9),
            [
                "length", "voids", "parts", "quiet",
                "length", "voids", "parts", "quiet", "length",
            ]
        )
    }

    func test之後再做幾趟以前的週不變() {
        let full = WeekNotes.all(WeekSample.steady(0 ..< 9))
        for weeks in 1 ..< 9 {
            let early = WeekNotes.all(WeekSample.steady(0 ..< weeks))
            XCTAssertEqual(early.count, weeks)
            for (key, note) in early {
                XCTAssertEqual(full[key], note, key)
            }
        }
    }

    func test改標籤長度以前的句子不變() {
        var state = WeekSample.steady(0 ..< 5)
        let before = WeekNotes.all(state)
        for index in state.settings.types.indices {
            state.settings.types[index].len = 90
        }
        XCTAssertEqual(WeekNotes.all(state), before)
    }

    func test空的紀錄沒有觀察() {
        XCTAssertTrue(WeekNotes.all(Store.blank()).isEmpty)
    }

    func test壞掉的日期鍵不算() {
        var state = WeekSample.steady(0 ..< 1)
        let before = WeekNotes.all(state)
        state.days["壞掉的鍵"] = state.days[WeekSample.key(0)]
        XCTAssertEqual(WeekNotes.all(state), before)
    }

    // MARK: 長度

    func test長度滿五趟才寫() {
        var state = Store.blank()
        WeekSample.fill(&state, 0, 0, kept: 4)
        XCTAssertEqual(kinds(state, 0 ..< 1), ["notEnough"])
        WeekSample.fill(&state, 0, 0, kept: 4, voided: 1)
        let note = WeekNotes.all(state)[WeekSample.key(0)]
        let outcome = LengthOutcome(onBell: 4, voidMinutes: [5])
        let line = WeekLength(typeId: "t1", len: 25, outcome: outcome)
        XCTAssertEqual(note, .found(.length(line)))
    }

    func test長度取趟數最多的標籤與它最後用的長度() {
        var state = Store.blank()
        let old = (0 ..< 9).map { WeekSample.bean(WeekSample.time(0, 0, 8 + $0), len: 50) }
        let new = (0 ..< 6).map { WeekSample.bean(WeekSample.time(0, 1, 8 + $0), len: 25) }
        let other = (0 ..< 5).map { index in
            WeekSample.bean(WeekSample.time(0, 2, 8 + index), len: 30, typeId: "t2")
        }
        state.days[WeekSample.key(0, 0)] = DayRecord(beans: old)
        state.days[WeekSample.key(0, 1)] = DayRecord(beans: new)
        state.days[WeekSample.key(0, 2)] = DayRecord(beans: other)
        let line = WeekLength(typeId: "t1", len: 25, outcome: LengthOutcome(onBell: 6))
        XCTAssertEqual(WeekNotes.all(state)[WeekSample.key(0)], .found(.length(line)))
    }

    func test認不出怎麼結束的舊紀錄不算() {
        XCTAssertEqual(find((0 ..< 9).map { _ in trip(0) }), [])
        let known = (0 ..< 5).map { _ in trip(0, isLengthKnown: true) }
        XCTAssertEqual(find(known).map(\.kind), [.length])
    }

    // MARK: 時段

    func test時段差剛好三成才寫照一天的先後() {
        let morning = block(.morning, kept: 7, voided: 3, last: 13)
        let night = block(.night, kept: 10, voided: 0, last: 13)
        let two = WeekFinding.parts(
            WeekPart(part: .morning, kept: 7, voided: 3),
            WeekPart(part: .night, kept: 10)
        )
        XCTAssertEqual(find(night + morning), [two])
        let close = block(.morning, kept: 8, voided: 2, last: 13)
        XCTAssertEqual(find(night + close), [])
    }

    func test時段兩段都要滿十趟跨十四天() {
        let night = block(.night, kept: 10, voided: 0, last: 13)
        XCTAssertEqual(find(night + block(.morning, kept: 1, voided: 8, last: 13)), [])
        XCTAssertEqual(find(night + block(.morning, kept: 1, voided: 9, last: 12)), [])
        XCTAssertEqual(find(night + block(.morning, kept: 1, voided: 9, last: 13)).count, 1)
        XCTAssertEqual(find(night), [])
    }

    func test時段三段都夠取差最多的兩段() {
        let trips = block(.dawn, kept: 5, voided: 5, last: 14)
            + block(.afternoon, kept: 9, voided: 1, last: 14)
            + block(.evening, kept: 2, voided: 8, last: 14)
        let two = WeekFinding.parts(
            WeekPart(part: .afternoon, kept: 9, voided: 1),
            WeekPart(part: .evening, kept: 2, voided: 8)
        )
        XCTAssertEqual(find(trips), [two])
    }

    func test時段照紀錄存的時區沒存的不猜() {
        // 2026-11-02 01:00 UTC：台北是上午九點，紐約是前一天晚上八點
        let start = 1_793_581_200_000.0
        func part(_ zone: String?) -> DayPart? {
            var state = Store.blank()
            state.days["2026-11-02"] = DayRecord(beans: [WeekSample.bean(start, zone: zone)])
            return WeekTrail(state).window(until: 0).first?.part
        }
        XCTAssertEqual(part("Asia/Taipei"), .morning)
        XCTAssertEqual(part("America/New_York"), .evening)
        XCTAssertNil(part(nil))
        XCTAssertNil(part("沒有這個時區"))
    }

    // MARK: 作廢停在哪

    func test作廢滿五趟分前中後段() {
        let four = [0, 9, 10, 19].map { trip(0, voidedAt: $0) }
        XCTAssertEqual(find(four), [])
        // 沒有原訂長度的舊作廢不算
        XCTAssertEqual(find(four + [trip(0, voidedAt: 5, len: nil)]), [])
        XCTAssertEqual(
            find(four + [trip(0, voidedAt: 20), trip(0, voidedAt: 30)]),
            [.voids(WeekVoids(early: 2, middle: 2, late: 2))]
        )
    }

    func test只看到那週為止的四週() {
        // 第 0 週作廢 5 筆，第 4 週已經看不到它們
        var state = Store.blank()
        WeekSample.fill(&state, 0, 0, kept: 1, voided: 5)
        for week in 1 ... 4 {
            WeekSample.fill(&state, week, 0, kept: 1)
        }
        XCTAssertEqual(
            kinds(state, 0 ..< 5),
            ["length", "voids", "quiet", "quiet", "notEnough"]
        )
        XCTAssertEqual(WeekTrail(state).window(until: 3).count, 9)
        XCTAssertEqual(WeekTrail(state).window(until: 4).count, 4)
    }

    // MARK: 斷了一陣子回來

    func test斷了回來那週不放下一週照常() {
        var state = WeekSample.steady(0 ..< 4)
        for week in 7 ..< 9 {
            for weekday in 0 ..< 5 {
                WeekSample.fill(&state, week, weekday, kept: 1, voided: 1)
            }
        }
        XCTAssertEqual(
            kinds(state, 0 ..< 9),
            ["length", "voids", "parts", "quiet", "none", "none", "none", "quiet", "length"]
        )
    }

    func test第一次用不算斷了回來() {
        XCTAssertEqual(kinds(WeekSample.steady(0 ..< 1), 0 ..< 1), ["length"])
    }
}
