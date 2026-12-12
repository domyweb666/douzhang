@testable import Douzhang
import XCTest

/// 分析頁重做的字（.analytics/2026-12-13-分析頁重做.md 的句子表）：平常、資料不夠、第一週、斷了回來。
final class AnalysisWordsTests: XCTestCase {
    /// 這週到週四（11/19）
    private func open(_ kind: CompareKind, minutes: Double = 515) -> CompareResult {
        CompareResult(
            unit: .week,
            isOpen: true,
            lastKey: "2026-11-19",
            current: PeriodSum(minutes: minutes, beans: 16, voids: 3),
            kind: kind
        )
    }

    func test這週比上週多寫多多少少的時候並列兩個數字() {
        var more = open(.compared(PeriodSum(minutes: 400, beans: 12, voids: 4)))
        more.usual = 350 ... 490
        XCTAssertEqual(Words.compareTitle(more, period: "這週"), "這週跟上週比起來呢？")
        XCTAssertEqual(
            Words.compareAnswer(more, period: "這週"),
            "到週四專注 8 小時 35 分，比上週同一段多 1 小時 55 分。"
        )
        XCTAssertEqual(
            Words.compareNote(more),
            "淡色那段是平常：過去四週同一段，你平常 5 小時 50 分到 8 小時 10 分。"
        )
        XCTAssertEqual(Words.compareNowLabel(more, period: "這週"), "這週・到週四")
        XCTAssertEqual(Words.comparePastLabel(more), "上週同一段")
        XCTAssertEqual(Words.factKeptNote(more), "上週同一段 12 顆")
        XCTAssertEqual(Words.factVoidNote(more), "上週同一段 4 顆")
        let fewer = open(.compared(PeriodSum(minutes: 400, beans: 12)), minutes: 310)
        XCTAssertEqual(
            Words.compareAnswer(fewer, period: "這週"),
            "到週四專注 5 小時 10 分，上週同一段是 6 小時 40 分。"
        )
        XCTAssertEqual(Words.factVoidNote(fewer), "上週同一段沒有")
        let same = open(.compared(PeriodSum(minutes: 510, beans: 15)))
        XCTAssertEqual(
            Words.compareAnswer(same, period: "這週"),
            "到週四專注 8 小時 35 分，跟上週同一段差不多。"
        )
    }

    func test上週這幾天沒有番茄與還要再用幾週() {
        var result = open(.noPrevious, minutes: 365)
        result.usualCount = 0
        XCTAssertEqual(
            Words.compareAnswer(result, period: "這週"),
            "上週這幾天沒有番茄，這次先不比。到週四專注 6 小時 5 分。"
        )
        XCTAssertEqual(Words.compareNote(result), "再用 3 週，這裡會多一段你平常的範圍。")
        XCTAssertEqual(Words.factKeptNote(result), "上週同一段沒有番茄")
        XCTAssertNil(Words.comparePastLabel(result))
    }

    func test第一週與斷了回來() {
        let first = open(.first(since: "2026-11-17"), minutes: 200)
        XCTAssertEqual(
            Words.compareAnswer(first, period: "這週"),
            "這是第一週，到週四專注 3 小時 20 分。下週一起，這裡會跟上週同一段比。"
        )
        XCTAssertEqual(Words.compareNowLabel(first, period: "這週"), "這週・週二到週四")
        XCTAssertEqual(Words.factKeptNote(first), "週二開始用")
        XCTAssertEqual(Words.compareNote(first), "用滿四週，這裡會多一段你平常的範圍。")
        let back = open(.back(start: "2026-10-26", sum: PeriodSum(minutes: 360, beans: 9)))
        XCTAssertEqual(
            Words.compareAnswer(back, period: "這週"),
            "到週四專注 8 小時 35 分。上一次有番茄的是 10月26日 那週，那週同一段 6 小時。"
        )
        XCTAssertNil(Words.compareNote(back))
        XCTAssertNil(Words.factKeptNote(back))
    }

    func test翻到以前與月() {
        var past = open(.compared(PeriodSum(minutes: 400, beans: 12)))
        past.isOpen = false
        XCTAssertEqual(Words.compareTitle(past, period: "11月9日 那週"), "11月9日 那週跟前一週比起來呢？")
        XCTAssertEqual(
            Words.compareAnswer(past, period: "11月9日 那週"),
            "11月9日 那週專注 8 小時 35 分，比前一週多 1 小時 55 分。"
        )
        var month = open(.first(since: "2026-11-03"), minutes: 60)
        month.unit = .month
        XCTAssertEqual(Words.compareTitle(month, period: "這個月"), "這個月跟上個月比起來呢？")
        XCTAssertEqual(
            Words.compareAnswer(month, period: "這個月"),
            "這是第一個月，到 19 日專注 1 小時。下個月起，這裡會跟上個月同一段比。"
        )
    }

    func test時間花在哪講前兩名差不多就並列() {
        let types = Store.presetTypes
        let edit = StatsTag(type: types[0], minutes: 200, beans: 4, share: 0)
        let write = StatsTag(type: types[1], minutes: 195, beans: 7, share: 0)
        let read = StatsTag(type: types[2], minutes: 125, beans: 5, share: 0)
        let one = types[0].name
        let two = types[1].name
        XCTAssertEqual(
            Words.whereAnswer([edit, read]),
            "\(one)最多，3 小時 20 分；\(types[2].name) 2 小時 5 分。"
        )
        XCTAssertEqual(
            Words.whereAnswer([edit, write]),
            "\(one)和\(two)差不多：3 小時 20 分、3 小時 15 分。"
        )
        XCTAssertEqual(Words.whereAnswer([read]), "都是\(types[2].name)，2 小時 5 分。")
        XCTAssertEqual(Words.whereQuestion("這週"), "這週時間花在哪？")
    }

    func test最近四週的小標() {
        var summary = RecentSummary(
            since: 0, fromKey: "2026-11-13", todayKey: "2026-12-10", beans: 60, voids: 13
        )
        XCTAssertEqual(Words.recentLine(summary), "11月13日到12月10日・收下 60 顆、作廢 13 顆")
        summary.usedDays = 3
        summary.voids = 0
        XCTAssertEqual(Words.recentLine(summary), "用了 3 天・收下 60 顆")
    }

    func test時段第一行() {
        var result = SlotResult(slots: [
            SlotCount(beans: 26, voids: 2),
            SlotCount(beans: 18, voids: 3),
            SlotCount(beans: 12, voids: 8),
            SlotCount(beans: 4),
        ])
        result.enough = true
        result.top = 0
        result.voidSlot = 2
        XCTAssertEqual(
            Words.slotAnswer(result),
            "上午收下最多，26 顆。晚上開始的番茄作廢比較多：20 顆裡 8 顆。"
        )
        result.top = nil
        result.voidSlot = nil
        result.voidEven = true
        XCTAssertEqual(Words.slotAnswer(result), "各時段收下的差不多。各時段作廢的差不多。")
        let early = SlotResult(slots: result.slots, spanDays: 7, beans: 16)
        XCTAssertEqual(
            Words.slotAnswer(early),
            "用滿兩週、收下 20 顆以後，這裡會說哪個時段比較做得完。現在用了 7 天、收下 16 顆。"
        )
        XCTAssertEqual(Words.slotAmount(SlotCount(beans: 26, voids: 2)), "26 顆・作廢 2")
        XCTAssertEqual(Words.slotAmount(SlotCount()), "沒有番茄")
        XCTAssertEqual(Words.slotAmount(SlotCount(voids: 1)), "作廢 1")
    }

    func test作廢停在哪的第一行原因與記一筆() {
        let tally = JotTally(
            notes: 15,
            pings: 8,
            reasons: [ReasonCount(reason: "有人找", count: 6), ReasonCount(reason: "念頭", count: 4)],
            unfilled: 1
        )
        let many = StopResult(
            bin: 5, columns: [7, 6], minutes: Array(repeating: 3, count: 13), early: 7, tally: tally
        )
        XCTAssertEqual(
            Words.stopAnswer(many, fresh: false, firstWeek: false), "13 顆裡 7 顆停在前 10 分鐘。"
        )
        XCTAssertEqual(Words.stopReasons(tally), "原因：有人找 6、念頭 4、沒選 1。")
        XCTAssertEqual(Words.stopJots(tally), "計時中記了 23 筆：念頭 15、有人找 8。")
        let one = StopResult(
            bin: 5, columns: [0, 1], minutes: [8], early: 1, reason: "訊息", tally: JotTally(pings: 2)
        )
        XCTAssertEqual(
            Words.stopAnswer(one, fresh: true, firstWeek: true), "作廢 1 顆，停在第 8 分鐘・有人找。"
        )
        XCTAssertEqual(Words.stopAnswer(one, fresh: true, firstWeek: false), "作廢 1 顆。")
        XCTAssertEqual(Words.stopJots(JotTally(pings: 2)), "計時中記了 2 筆。")
        XCTAssertNil(Words.stopReasons(JotTally(reasons: [ReasonCount(reason: "卡住", count: 2)])))
        let none = StopResult(bin: 5, columns: [0, 0], minutes: [], early: 0, tally: JotTally())
        XCTAssertEqual(
            Words.stopAnswer(none, fresh: false, firstWeek: false), "這四週沒有作廢，也沒有記一筆。"
        )
        XCTAssertEqual(
            Words.stopAnswer(none, fresh: true, firstWeek: true), "這幾天沒有作廢，也沒有記一筆。"
        )
    }

    func test每個標籤的長度() {
        let stops = [6, 9, 15, 18]
        let outcome = LengthOutcome(onBell: 21, flowed: 6, doneEarly: 1, voidMinutes: stops)
        XCTAssertEqual(
            Words.lengthCounts(outcome),
            "32 顆：響了就收 21、延長 6、提早做完 1、作廢 4。作廢的停在第 6 到 18 分鐘。"
        )
        XCTAssertEqual(
            Words.lengthCounts(LengthOutcome(onBell: 7, flowed: 1, voidMinutes: [14])),
            "9 顆：響了就收 7、延長 1、作廢 1。作廢的停在第 14 分鐘。"
        )
        let type = Store.presetTypes[1]
        XCTAssertEqual(
            Words.lengthWait(type, outcome: LengthOutcome(onBell: 4)),
            "現在 50 分，再 1 顆，這裡會列出它們怎麼結束的。"
        )
        let often = LengthOutcome(onBell: 2, flowed: 6)
        let flowed = LengthRow(type: Store.defaultType, outcome: often)
        let early = LengthOutcome(onBell: 15, voidMinutes: [1, 2, 3, 4, 5])
        let voided = LengthRow(type: type, outcome: early)
        let lead = LengthLead(flowed: flowed, voided: voided, any: true)
        XCTAssertEqual(
            Words.lengthLeadLine(lead),
            "\(Store.defaultType.name)延長了 6 次；\(type.name) 20 顆裡作廢 5 顆。"
        )
        XCTAssertEqual(Words.lengthLeadLine(LengthLead(any: true)), "各標籤多半響了就收。")
        XCTAssertNil(Words.lengthLeadLine(LengthLead()))
    }
}
