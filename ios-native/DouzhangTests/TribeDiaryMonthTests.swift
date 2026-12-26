@testable import Douzhang
import XCTest

/// 日記的「整個月」（Core/DiaryMonth.swift 與它的字）。
/// 2026 年 11 月 1 日是星期日、30 日是星期一：這個月要排六列。
final class TribeDiaryMonthTests: XCTestCase {
    private let month = Sample.key(18)
    private let today = Sample.key(20)

    private func built(_ typeId: String, _ tier: Int, day: Int, hour: Int) -> TribePlot {
        var plot = TribeSample.plot(typeId, tier: tier)
        plot.startedAt = Moment.local(2026, 11, day, hour)
        plot.doneAt = Moment.local(2026, 11, day, hour)
        return plot
    }

    private func cell(_ days: [DiaryDay], _ key: String) -> DiaryMonthCell? {
        DiaryMonth.weeks(days, month: month, todayKey: today)
            .flatMap { $0 }
            .first { $0.key == key }
    }

    func test一列一週前後補滿別月的日子() {
        let weeks = DiaryMonth.weeks([], month: month, todayKey: today)
        XCTAssertEqual(weeks.count, 6)
        XCTAssertTrue(weeks.allSatisfy { $0.count == 7 })
        let cells = weeks.flatMap { $0 }
        XCTAssertEqual(cells.first?.key, "2026-10-26")
        XCTAssertEqual(cells.last?.key, "2026-12-06")
        XCTAssertEqual(cells.filter { !$0.isOutside }.map(\.key), (1 ... 30).map { Sample.key($0) })
        XCTAssertEqual(cells.filter(\.isToday).map(\.key), [today])
        XCTAssertTrue(cells.allSatisfy { !$0.hasKnots && $0.trips == 0 && $0.mark == nil })
    }

    func test剛好從星期一開始的月不多補一列() {
        // 2026 年 6 月 1 日是星期一、30 日是星期二
        let june = DiaryMonth.weeks([], month: "2026-06-15", todayKey: today)
        XCTAssertEqual(june.first?.first?.key, "2026-06-01")
        XCTAssertEqual(june.count, 5)
        XCTAssertEqual(DiaryMonth.weeks([], month: "壞掉的鍵", todayKey: today), [])
    }

    func test色塊照收下的先後疊最多五塊() {
        let beans = (0 ..< 8).map { hour in
            November.bean(18, 8 + hour, 0, len: 25, typeId: hour == 0 ? "t2" : "t1")
        }
        let days = DiaryRope.days(TribeSample.oneDay(beans.reversed(), day: 18))
        let found = cell(days, Sample.key(18))
        XCTAssertEqual(found?.blocks, ["t2", "t1", "t1", "t1", "t1"])
        XCTAssertEqual(found?.more, 3)
        XCTAssertEqual(found?.trips, 8)
        XCTAssertEqual(found?.hasKnots, true)
    }

    func test只有作廢的那天是空心的() {
        var state = TribeSample.oneDay([November.bean(18, 9, 0, len: 25)], day: 18)
        state.days[Sample.key(18)]?.voids = [Sample.voided(18, 8, minute: 5)]
        state.days[Sample.key(19)] = DayRecord(voids: [Sample.voided(19, 8, minute: 5)])
        let days = DiaryRope.days(state)
        XCTAssertEqual(cell(days, Sample.key(18))?.isHollow, false)
        let hollow = cell(days, Sample.key(19))
        XCTAssertEqual(hollow?.isHollow, true)
        XCTAssertEqual(hollow.map(WordsDiary.monthCellSpoken), "星期四，11月19日，沒有收下的")
    }

    func test小圖是那天最後蓋好的那一棟() {
        let plots = [
            0: built("t1", 1, day: 18, hour: 9),
            1: built("t2", 1, day: 18, hour: 15),
            2: built("t1", 2, day: 21, hour: 9),
        ]
        let state = TribeSample.oneDay([November.bean(18, 8, 0, len: 25)], day: 18)
        let days = DiaryRope.days(state, tribe: DiaryTribe(plots: plots))
        XCTAssertEqual(cell(days, Sample.key(18))?.mark?.plot, 1)
        // 沒有收下、只有部落的事的日子也點得回去
        XCTAssertEqual(cell(days, Sample.key(21))?.hasKnots, true)
        XCTAssertEqual(cell(days, Sample.key(21))?.trips, 0)
        // 部落關掉就沒有小圖
        XCTAssertNil(cell(DiaryRope.days(state), Sample.key(18))?.mark)
    }

    func test這個月只算一號到月底() {
        var state = TribeSample.oneDay([November.bean(18, 9, 0, len: 25, flow: 5)], day: 18)
        state.days["2026-10-31"] = DayRecord(beans: [November.bean(1, 0, 0, len: 25)])
        state.days["2026-12-01"] = DayRecord(beans: [November.bean(30, 23, 0, len: 25)])
        var tree = TreeLog()
        tree.nodes["tech:0:t2"] = TreeBuy(parts: [:], time: Moment.local(2026, 11, 18, 10))
        let tribe = DiaryTribe(
            plots: [0: built("t1", 1, day: 18, hour: 11)],
            tree: tree,
            stickers: [
                "first": Date(timeIntervalSince1970: Moment.local(2026, 11, 18, 12) / 1000),
                "ten": Date(timeIntervalSince1970: Moment.local(2026, 11, 18, 13) / 1000),
            ]
        )
        let sum = DiaryMonth.sum(state, days: DiaryRope.days(state, tribe: tribe), month: month)
        XCTAssertEqual(sum.minutes, 30)
        XCTAssertEqual(sum.trips, 1)
        XCTAssertEqual(sum.built.map(\.plot), [0])
        XCTAssertEqual(sum.learned, 1)
        XCTAssertEqual(sum.stickers, 2)
        XCTAssertEqual(sum.tags.map(\.id), ["t1"])
    }
}

/// 「這個月」那一段的句子：沒有的那半句不寫，不寫 0。
final class TribeDiaryMonthWordsTests: XCTestCase {
    private func sum(
        minutes: Double = 0,
        trips: Int = 0,
        voids: Int = 0,
        built: [TribeRaise] = [],
        learned: Int = 0,
        stickers: Int = 0
    ) -> DiaryMonthSum {
        DiaryMonthSum(
            minutes: minutes,
            trips: trips,
            voids: voids,
            hasKnots: trips + voids + built.count + learned + stickers > 0,
            built: built,
            learned: learned,
            stickers: stickers,
            tags: []
        )
    }

    private func raise(_ tier: Int, god: TribeGod = .earth) -> TribeRaise {
        TribeRaise(time: 0, typeId: "t1", god: god, tagName: "", tier: tier, plot: tier)
    }

    func test專注那一行() {
        let full = sum(minutes: 540, trips: 12)
        XCTAssertEqual(
            WordsDiary.monthFocus(full, got: 540),
            "專注 9 小時，收下 12 趟，換到 540 份。"
        )
        XCTAssertEqual(WordsDiary.monthFocus(full, got: nil), "專注 9 小時，收下 12 趟。")
        XCTAssertEqual(WordsDiary.monthFocus(full, got: 0), "專注 9 小時，收下 12 趟。")
        XCTAssertEqual(WordsDiary.monthFocus(sum(trips: 1), got: nil), "收下 1 趟。")
    }

    func test沒有紀錄與只有作廢() {
        XCTAssertEqual(WordsDiary.monthFocus(sum(), got: nil), "這個月還沒有紀錄。")
        XCTAssertEqual(WordsDiary.monthFocus(sum(voids: 1), got: nil), "沒有收下的。")
        XCTAssertNil(WordsDiary.monthFocus(sum(learned: 1), got: nil))
        XCTAssertNil(WordsDiary.monthTribe(sum(minutes: 25, trips: 1)))
    }

    func test部落那一行() {
        let one = WordsTribe.buildingName(.earth, tier: 1)
        let some = sum(built: [raise(1), raise(1)], learned: 2, stickers: 2)
        XCTAssertEqual(WordsDiary.monthTribe(some), "蓋好\(one)，學會 2 樣，拿到 2 張貼紙。")
        let names = (1 ... 3).map { WordsTribe.buildingName(.earth, tier: $0) }
        let many = sum(built: (1 ... 5).map { raise($0) })
        XCTAssertEqual(
            WordsDiary.monthTribe(many),
            "蓋好\(names.joined(separator: "、"))等 5 樣。"
        )
    }

    func test標題與圖例() {
        XCTAssertEqual(WordsDiary.monthSumTitle(Sample.key(1), isNow: true), "這個月")
        XCTAssertEqual(WordsDiary.monthSumTitle(Sample.key(1), isNow: false), "11 月")
        XCTAssertEqual(WordsDiary.legend(tag: "工作", goods: .grain), "工作換穀子")
        XCTAssertEqual(WordsDiary.legend(tag: "工作", goods: nil), "工作")
    }
}
