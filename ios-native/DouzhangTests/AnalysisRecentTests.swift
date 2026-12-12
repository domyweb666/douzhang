@testable import Douzhang
import XCTest

/// 分析頁下半段（N2 時段、N3 作廢停在哪、N4 長度、小標）：最近四週，不跟 ‹ › 換段。
final class RecentSummaryTests: XCTestCase {
    /// 11/28 星期六中午：四週從 10/31 中午算起
    private let now = Moment.local(2026, 11, 28, 12)

    func test小標數四週裡收下與作廢四週以前的不算() {
        let state = AnalysisSample.state(
            [AnalysisSample.bean(10, 20, 9), AnalysisSample.bean(11, 2, 9)],
            voids: [AnalysisSample.voided(11, 3, 9, minute: 6)]
        )
        let summary = Analysis.recent(state, now: now)
        XCTAssertEqual(summary.beans, 1)
        XCTAssertEqual(summary.voids, 1)
        XCTAssertEqual(summary.fromKey, "2026-10-31")
        XCTAssertEqual(summary.todayKey, "2026-11-28")
        // 10/20 就在用了：不寫用了幾天
        XCTAssertNil(summary.usedDays)
        XCTAssertFalse(summary.firstWeek)
    }

    func test剛開始用寫用了幾天第一週另外記() {
        let state = AnalysisSample.state([AnalysisSample.bean(11, 24, 9)])
        let summary = Analysis.recent(state, now: now)
        XCTAssertEqual(summary.usedDays, 5)
        XCTAssertTrue(summary.firstWeek)
        let older = AnalysisSample.state([AnalysisSample.bean(11, 20, 9)])
        XCTAssertEqual(Analysis.recent(older, now: now).usedDays, 9)
        XCTAssertFalse(Analysis.recent(older, now: now).firstWeek)
    }
}

/// 第 3 張（N2）：哪個時段比較做得完。
final class SlotTests: XCTestCase {
    private let now = Moment.local(2026, 11, 28, 12)

    func test幾點落在哪個時段() {
        XCTAssertEqual(Analysis.slotIndex(6), 0)
        XCTAssertEqual(Analysis.slotIndex(11), 0)
        XCTAssertEqual(Analysis.slotIndex(12), 1)
        XCTAssertEqual(Analysis.slotIndex(18), 2)
        XCTAssertEqual(Analysis.slotIndex(23), 2)
        XCTAssertEqual(Analysis.slotIndex(0), 3)
        XCTAssertEqual(Analysis.slotIndex(5), 3)
    }

    func test時段照那一筆存的時區算() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        let parts = DateComponents(year: 2026, month: 11, day: 18, hour: 9)
        let date = calendar.date(from: parts) ?? Date()
        let start = date.timeIntervalSince1970 * Params.msPerSecond
        XCTAssertEqual(Analysis.hour(start, zone: "Asia/Taipei"), 9)
        // 同一刻在紐約是前一天晚上八點
        XCTAssertEqual(Analysis.hour(start, zone: "America/New_York"), 20)
    }

    /// 11/8 起二十天，上午 12 顆、下午 5 顆、晚上 6 顆加作廢 4 顆。
    private func busy() -> AppState {
        var beans: [Bean] = []
        for day in 8 ..< 20 {
            beans.append(AnalysisSample.bean(11, day, 9))
        }
        for day in 20 ..< 25 {
            beans.append(AnalysisSample.bean(11, day, 14))
        }
        for day in 20 ..< 26 {
            beans.append(AnalysisSample.bean(11, day, 20))
        }
        let voids = (20 ..< 24).map { AnalysisSample.voided(11, $0, 21, minute: 8) }
        return AnalysisSample.state(beans, voids: voids)
    }

    func test夠了才說哪段收下最多作廢比例差三成才點名() {
        let result = Analysis.slots(busy(), now: now)
        XCTAssertEqual(result.slots[0], SlotCount(beans: 12, voids: 0))
        XCTAssertEqual(result.slots[1], SlotCount(beans: 5, voids: 0))
        XCTAssertEqual(result.slots[2], SlotCount(beans: 6, voids: 4))
        XCTAssertEqual(result.spanDays, 21)
        XCTAssertEqual(result.beans, 23)
        XCTAssertTrue(result.enough)
        XCTAssertEqual(result.top, 0)
        XCTAssertEqual(result.voidSlot, 2)
        XCTAssertFalse(result.voidEven)
    }

    func test不到兩週或不到二十顆不下結論計數照給() {
        let state = AnalysisSample.state(
            [AnalysisSample.bean(11, 25, 9), AnalysisSample.bean(11, 26, 15)],
            voids: [AnalysisSample.voided(11, 26, 2, minute: 6)]
        )
        let result = Analysis.slots(state, now: now)
        XCTAssertFalse(result.enough)
        XCTAssertNil(result.top)
        XCTAssertNil(result.voidSlot)
        XCTAssertEqual(result.spanDays, 4)
        XCTAssertEqual(result.slots[3].voids, 1)
    }

    func test差不多就不點名() {
        var beans: [Bean] = []
        for day in 8 ..< 19 {
            beans.append(AnalysisSample.bean(11, day, 9))
            beans.append(AnalysisSample.bean(11, day, 14))
        }
        let result = Analysis.slots(AnalysisSample.state(beans), now: now)
        XCTAssertTrue(result.enough)
        XCTAssertNil(result.top)
        // 兩段都夠比、都沒作廢：作廢差不多
        XCTAssertTrue(result.voidEven)
    }

    func test沒有開始時刻的舊番茄不算作廢的往回推() {
        var old = AnalysisSample.bean(11, 20, 9)
        old.start = nil
        var lost = AnalysisSample.voided(11, 20, 20, minute: 30)
        lost.start = nil
        lost.zone = nil
        let result = Analysis.slots(AnalysisSample.state([old], voids: [lost]), now: now)
        XCTAssertEqual(result.beans, 0)
        XCTAssertEqual(result.slots[2].voids, 1)
    }
}

/// 第 4 張（N3）：作廢停在哪裡。
final class StopTests: XCTestCase {
    private let now = Moment.local(2026, 11, 28, 12)

    func test一格五分鐘全長是最長的標籤前十分鐘另外數() {
        let voids = [3, 7, 12, 49].enumerated().map { entry in
            AnalysisSample.voided(11, 20 + entry.offset, 9, minute: entry.element)
        }
        let result = Analysis.stops(AnalysisSample.state([], voids: voids), now: now)
        // 預設標籤最長 50 分
        XCTAssertEqual(result.bin, 5)
        XCTAssertEqual(result.span, 50)
        XCTAssertEqual(result.columns, [1, 1, 1, 0, 0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.minutes, [3, 7, 12, 49])
        XCTAssertEqual(result.early, 2)
        XCTAssertEqual(result.voids, 4)
        XCTAssertEqual(result.reason, "")
    }

    func test超過一小時一格改十分鐘停得比標籤晚的也放得下() {
        let voids = [AnalysisSample.voided(11, 20, 9, minute: 70, reason: "卡住")]
        let result = Analysis.stops(AnalysisSample.state([], voids: voids), now: now)
        XCTAssertEqual(result.bin, 10)
        XCTAssertEqual(result.columns.count, 8)
        XCTAssertEqual(result.columns.last, 1)
        XCTAssertEqual(result.reason, "卡住")
    }

    func test沒有作廢也有記一筆的計數() {
        var kept = AnalysisSample.bean(11, 20, 9)
        kept.notes = ["回信"]
        let result = Analysis.stops(AnalysisSample.state([kept]), now: now)
        XCTAssertEqual(result.voids, 0)
        XCTAssertEqual(result.tally.notes, 1)
        XCTAssertEqual(result.columns.reduce(0, +), 0)
    }
}

/// 第 5 張（N4）：每個標籤現在的長度。
final class LengthRowTests: XCTestCase {
    private let now = Moment.local(2026, 11, 28, 12)

    func test四週裡用過的標籤照設定的順序結果只算現在的長度() {
        let state = AnalysisSample.state([
            AnalysisSample.bean(11, 20, 9, len: 50, typeId: "t2", zone: "Asia/Taipei"),
            AnalysisSample.bean(11, 21, 9, zone: "Asia/Taipei"),
            // 改長度以前的 30 分不算進 25 分的結果，可是標籤照列
            AnalysisSample.bean(11, 22, 9, len: 30, zone: "Asia/Taipei"),
            // 四週以前的不算用過
            AnalysisSample.bean(10, 20, 9, typeId: "t3", zone: "Asia/Taipei"),
        ])
        let rows = Analysis.lengthRows(state, now: now)
        XCTAssertEqual(rows.map(\.type.id), ["t1", "t2"])
        XCTAssertEqual(rows[0].outcome.total, 1)
        XCTAssertEqual(rows[1].outcome.onBell, 1)
        XCTAssertFalse(rows[0].enough)
    }

    func test十一月二十二日以前沒存原訂長度的作廢不算() {
        let lost = AnalysisSample.voided(11, 20, 9, minute: 8, len: nil)
        let rows = Analysis.lengthRows(AnalysisSample.state([], voids: [lost]), now: now)
        XCTAssertEqual(rows.map(\.type.id), ["t1"])
        XCTAssertEqual(rows[0].outcome.total, 0)
    }

    func test第一行點名延長最多與作廢最多的各至少三次() {
        let type = Store.defaultType
        let flowed = LengthRow(type: type, outcome: LengthOutcome(onBell: 2, flowed: 4))
        let voided = LengthRow(
            type: Store.presetTypes[1],
            outcome: LengthOutcome(onBell: 2, voidMinutes: [5, 8, 30])
        )
        let few = LengthRow(type: Store.presetTypes[2], outcome: LengthOutcome(flowed: 3))
        let lead = Analysis.lengthLead([flowed, voided, few])
        XCTAssertEqual(lead.flowed, flowed)
        XCTAssertEqual(lead.voided, voided)
        XCTAssertTrue(lead.any)
        let calm = Analysis.lengthLead([LengthRow(type: type, outcome: LengthOutcome(onBell: 6))])
        XCTAssertNil(calm.flowed)
        XCTAssertNil(calm.voided)
        XCTAssertTrue(calm.any)
        XCTAssertFalse(Analysis.lengthLead([few]).any)
    }
}
