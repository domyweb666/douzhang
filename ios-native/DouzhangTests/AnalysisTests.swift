@testable import Douzhang
import XCTest

/// 分析頁重做的假資料。2026 年 11 月 16 日是星期一。時刻用本地時間造；時區預設不填（照手機的時區算時段）。
enum AnalysisSample {
    static func bean(
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        _ past: Int = 0,
        len: Double = 25,
        flow: Double = 0,
        typeId: String = "t1",
        zone: String? = nil
    ) -> Bean {
        let start = Moment.local(2026, month, day, hour, past)
        return Bean(
            keptAt: start + (len + flow) * Moment.minute,
            typeId: typeId,
            len: len,
            clue: "",
            notes: [],
            pings: [],
            flow: flow,
            start: start,
            zone: zone
        )
    }

    static func voided(
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        minute: Int,
        reason: String = "",
        typeId: String = "t1",
        len: Double? = 25,
        zone: String? = nil
    ) -> VoidEntry {
        let start = Moment.local(2026, month, day, hour)
        return VoidEntry(
            voidedAt: start + Double(minute) * Moment.minute,
            typeId: typeId,
            minute: minute,
            reason: reason,
            text: "",
            start: start,
            zone: zone,
            len: len
        )
    }

    /// 一筆放在它開始那天（跟 Machine 收下、作廢時一樣）。
    static func state(_ beans: [Bean], voids: [VoidEntry] = []) -> AppState {
        var state = Store.blank()
        for bean in beans {
            state.days[Store.dayKey(bean.began), default: DayRecord()].beans.append(bean)
        }
        for entry in voids {
            state.days[Store.dayKey(entry.began), default: DayRecord()].voids.append(entry)
        }
        return state
    }
}

/// 第 1 張（N1）：這一段跟上一段的同一段比。
final class CompareTests: XCTestCase {
    /// 11/19 星期四中午
    private let now = Moment.local(2026, 11, 19, 12)

    private func week(_ state: AppState, selected: String = "2026-11-19") -> CompareResult {
        Analysis.compare(state, range: .week, selected: selected, now: now)
    }

    func test上週同一段比到同一個星期幾的同一個鐘點() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(11, 9, 9),
            AnalysisSample.bean(11, 12, 10),
            // 上週四下午、上週五：這週還沒到，不算
            AnalysisSample.bean(11, 12, 15),
            AnalysisSample.bean(11, 13, 9),
            AnalysisSample.bean(11, 16, 9),
            AnalysisSample.bean(11, 19, 10, flow: 5),
        ], voids: [AnalysisSample.voided(11, 12, 9, minute: 6)])
        let result = week(state)
        XCTAssertTrue(result.isOpen)
        XCTAssertEqual(result.lastKey, "2026-11-19")
        XCTAssertEqual(result.current, PeriodSum(minutes: 55, beans: 2, voids: 0))
        XCTAssertEqual(result.kind, .compared(PeriodSum(minutes: 50, beans: 2, voids: 1)))
        XCTAssertEqual(result.previous, PeriodSum(minutes: 50, beans: 2, voids: 1))
        // 過去四週只有一週有番茄：還不畫平常
        XCTAssertNil(result.usual)
        XCTAssertEqual(result.usualCount, 1)
    }

    func test平常是過去四週同一段最少到最多沒番茄的週不算() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(10, 19, 15),
            AnalysisSample.bean(10, 26, 9),
            AnalysisSample.bean(10, 26, 10),
            AnalysisSample.bean(10, 26, 11),
            AnalysisSample.bean(11, 2, 9),
            AnalysisSample.bean(11, 2, 10),
            AnalysisSample.bean(11, 9, 9),
            AnalysisSample.bean(11, 16, 9),
        ])
        let result = week(state)
        // 10/19 那週的是下午三點以後（星期一），比的那段到星期四中午所以算得進去
        XCTAssertEqual(result.usualCount, 4)
        XCTAssertEqual(result.usual, 25 ... 75)
        let fewer = AnalysisSample.state([
            AnalysisSample.bean(10, 26, 9),
            AnalysisSample.bean(11, 2, 9),
            AnalysisSample.bean(11, 16, 9),
        ])
        XCTAssertNil(week(fewer).usual)
        XCTAssertEqual(week(fewer).usualCount, 2)
    }

    func test第一週照第一筆那天() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(11, 17, 9),
            AnalysisSample.bean(11, 18, 9),
        ])
        let result = week(state)
        XCTAssertEqual(result.kind, .first(since: "2026-11-17"))
        XCTAssertNil(result.usual)
    }

    func test上週這幾天沒有番茄先不比() {
        // 上週五才開始用：上週一到週四中午沒有番茄
        let state = AnalysisSample.state([
            AnalysisSample.bean(11, 13, 9),
            AnalysisSample.bean(11, 16, 9),
        ])
        XCTAssertEqual(week(state).kind, .noPrevious)
        XCTAssertNil(week(state).previous)
    }

    func test斷了一陣子回來跟斷之前最後一段有番茄的比() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(10, 19, 9),
            AnalysisSample.bean(10, 20, 9),
            AnalysisSample.bean(10, 26, 9),
            AnalysisSample.bean(11, 16, 9),
        ])
        let result = week(state)
        XCTAssertEqual(
            result.kind,
            .back(start: "2026-10-26", sum: PeriodSum(minutes: 25, beans: 1, voids: 0))
        )
        XCTAssertNil(result.usual)
    }

    func test這一段沒有收下的番茄是空的() {
        let state = AnalysisSample.state(
            [AnalysisSample.bean(11, 9, 9)],
            voids: [AnalysisSample.voided(11, 17, 9, minute: 7)]
        )
        let result = week(state)
        XCTAssertEqual(result.kind, .empty)
        XCTAssertEqual(result.current.voids, 1)
    }

    func test翻到以前的週是整週對整週() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(11, 2, 9),
            AnalysisSample.bean(11, 8, 22),
            AnalysisSample.bean(11, 13, 21),
        ])
        let result = week(state, selected: "2026-11-11")
        XCTAssertFalse(result.isOpen)
        XCTAssertEqual(result.lastKey, "2026-11-15")
        XCTAssertEqual(result.current.beans, 1)
        XCTAssertEqual(result.kind, .compared(PeriodSum(minutes: 50, beans: 2, voids: 0)))
    }

    func test跨午夜的那顆算在開始那天那一週() {
        // 星期日 23:50 開始、星期一 00:15 收下：放在星期日，是上週的
        var state = AnalysisSample.state([AnalysisSample.bean(11, 16, 9)])
        let late = AnalysisSample.bean(11, 15, 23, 50)
        state.days["2026-11-15", default: DayRecord()].beans.append(late)
        let result = week(state)
        XCTAssertEqual(result.current.beans, 1)
        // 上週同一段到星期四中午，星期日那顆不在裡面
        XCTAssertEqual(result.kind, .noPrevious)
        let whole = week(state, selected: "2026-11-15")
        XCTAssertEqual(whole.current.beans, 1)
    }

    func test沒有開始時刻的舊番茄照收下時刻截() {
        var old = AnalysisSample.bean(11, 12, 11, 50)
        old.start = nil
        var state = AnalysisSample.state([AnalysisSample.bean(11, 16, 9)])
        state.days["2026-11-12", default: DayRecord()].beans.append(old)
        // 收下是 12:15，比星期四中午晚：不算
        XCTAssertEqual(week(state).kind, .noPrevious)
    }

    func test月比上個月同一天同一個鐘點() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(10, 5, 9),
            AnalysisSample.bean(10, 19, 15),
            AnalysisSample.bean(10, 25, 9),
            AnalysisSample.bean(11, 3, 9),
        ])
        let result = Analysis.compare(state, range: .month, selected: "2026-11-19", now: now)
        XCTAssertEqual(result.unit, .month)
        XCTAssertEqual(result.kind, .compared(PeriodSum(minutes: 25, beans: 1, voids: 0)))
    }

    func test上個月沒有那一天就算到月底() {
        let end = Moment.local(2026, 3, 31, 12)
        let state = AnalysisSample.state([
            AnalysisSample.bean(2, 28, 20),
            AnalysisSample.bean(3, 2, 9),
        ])
        let result = Analysis.compare(state, range: .month, selected: "2026-03-31", now: end)
        XCTAssertEqual(result.kind, .compared(PeriodSum(minutes: 25, beans: 1, voids: 0)))
    }

    func test一段的天數與第一天() {
        XCTAssertEqual(Analysis.periodDays(.week, start: "2026-11-16").count, 7)
        XCTAssertEqual(Analysis.periodDays(.month, start: "2026-02-01").count, 28)
        XCTAssertEqual(Analysis.periodStart(.month, of: "2026-11-19"), "2026-11-01")
        XCTAssertEqual(Analysis.periodStart(.week, of: "2026-11-22"), "2026-11-16")
        XCTAssertEqual(Analysis.unit(.month), .month)
        XCTAssertEqual(Analysis.unit(.week), .week)
    }
}
