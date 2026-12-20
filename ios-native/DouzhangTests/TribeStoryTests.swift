@testable import Douzhang
import XCTest

/// 精怪：記過念頭、記過有人找的番茄，一天每種最多算 2 次，滿 10 次學會。
final class TribeSpiritTests: XCTestCase {
    private func noted(_ day: Int, _ hour: Int, notes: Bool = true, pings: Bool = false) -> Bean {
        var bean = November.bean(day, hour, 0, len: 5)
        bean.notes = notes ? ["買牛奶"] : []
        bean.pings = pings ? ["同事"] : []
        return bean
    }

    /// 連續幾天，每天五顆都記了念頭。
    private func busy(days: Int) -> AppState {
        var state = Store.blank()
        for day in 1 ... days {
            state.days[Sample.key(day)] = DayRecord(beans: (8 ..< 13).map { noted(day, $0) })
        }
        return state
    }

    func test固定兩種沒記過是零() {
        let spirits = TribeSample.shot(Store.blank()).spirits
        XCTAssertEqual(spirits.map(\.kind), [.chatter, .knocker])
        XCTAssertEqual(spirits.map(\.count), [0, 0])
        XCTAssertEqual(spirits.map(\.need), [10, 10])
        XCTAssertEqual(spirits.map(\.learned), [false, false])
    }

    func test一天每種最多算兩次() {
        XCTAssertEqual(TribeSample.shot(busy(days: 1)).spirits[0].count, 2)
        XCTAssertEqual(TribeSample.shot(busy(days: 4)).spirits[0].count, 8)
        XCTAssertFalse(TribeSample.shot(busy(days: 4)).spirits[0].learned)
    }

    func test滿十次學會之後不再往上數() {
        XCTAssertTrue(TribeSample.shot(busy(days: 5)).spirits[0].learned)
        let more = TribeSample.shot(busy(days: 7)).spirits[0]
        XCTAssertEqual(more.count, 10)
        XCTAssertTrue(more.learned)
    }

    func test念頭與有人找分開算一顆兩種都記就各算一次() {
        let beans = [
            noted(3, 8, notes: true, pings: true),
            noted(3, 9, notes: false, pings: true),
            noted(3, 10, notes: false, pings: true),
            noted(3, 11, notes: false, pings: false),
        ]
        let spirits = TribeSample.shot(TribeSample.oneDay(beans)).spirits
        XCTAssertEqual(spirits.map(\.count), [1, 2])
    }
}

/// 神諭：只看上一個完整的週（週一到週日）。now 是 11 月 18 日星期三，上一週是 9 日到 15 日。
final class TribeOracleTests: XCTestCase {
    private func week(_ days: [Int: [Bean]]) -> AppState {
        var state = Store.blank()
        for (day, beans) in days {
            state.days[Sample.key(day)] = DayRecord(beans: beans)
        }
        return state
    }

    private func parts(_ hours: [Int]) -> [DayPart] {
        hours.map { TribeRule.part(hour: $0) }
    }

    func test上一週的總分鐘最常的時段最多的標籤() throws {
        let state = week([
            10: [November.bean(10, 9, 0, len: 50, typeId: "t2")],
            11: [November.bean(11, 14, 0, len: 25, typeId: "t3", flow: 15)],
            12: [November.bean(12, 10, 30, len: 25, typeId: "t2")],
        ])
        let oracle = try XCTUnwrap(TribeSample.shot(state).oracle)
        XCTAssertEqual(oracle.weekKey, "2026-11-09")
        XCTAssertEqual(oracle.minutes, 115)
        XCTAssertEqual(oracle.bestPart, .morning)
        XCTAssertEqual(oracle.topGod, .forge)
        XCTAssertEqual(oracle.topTagName, "工作")
    }

    func test這週與更早的不算() throws {
        let state = week([
            8: [November.bean(8, 20, 0, len: 90, typeId: "t5")],
            15: [November.bean(15, 6, 0, len: 25, typeId: "t4")],
            16: [November.bean(16, 20, 0, len: 90, typeId: "t5")],
        ])
        let oracle = try XCTUnwrap(TribeSample.shot(state).oracle)
        XCTAssertEqual(oracle.minutes, 25)
        XCTAssertEqual(oracle.bestPart, .dawn)
        XCTAssertEqual(oracle.topGod, .stars)
    }

    func test上一週沒有番茄就沒有神諭() {
        let state = week([
            8: [November.bean(8, 20, 0, len: 90)],
            17: [November.bean(17, 9, 0, len: 25)],
        ])
        XCTAssertNil(TribeSample.shot(state).oracle)
    }

    func test自訂標籤最多時帶標籤名() throws {
        var state = week([13: [November.bean(13, 23, 30, len: 40, typeId: "c1")]])
        state.settings.types.append(TagType(id: "c1", name: "畫畫", len: 40, color: .blue))
        let oracle = try XCTUnwrap(TribeSample.shot(state).oracle)
        XCTAssertEqual(oracle.bestPart, .night)
        XCTAssertEqual(oracle.topGod, .nameless)
        XCTAssertEqual(oracle.topTagName, "畫畫")
        XCTAssertEqual(WordsTribe.oracleLines(oracle).last, "無名之神（畫畫）收到最多。")
    }

    func test時段的界線() {
        XCTAssertEqual(parts([23, 0, 4]), [.night, .night, .night])
        XCTAssertEqual(parts([5, 7]), [.dawn, .dawn])
        XCTAssertEqual(parts([8, 11]), [.morning, .morning])
        XCTAssertEqual(parts([12, 17]), [.afternoon, .afternoon])
        XCTAssertEqual(parts([18, 22]), [.evening, .evening])
    }
}

/// 部落史：收下的番茄、到了新時代、蓋好的建築，新的在前，最多 30 條。
final class TribeHistoryTests: XCTestCase {
    func test新的在前而且有寫在做什麼才帶() {
        var early = November.bean(3, 9, 0, len: 25, typeId: "t2")
        early.doing = "寫第三節"
        let late = November.bean(3, 14, 0, len: 50, typeId: "t3", flow: 10)
        let history = TribeSample.shot(TribeSample.oneDay([early, late])).history
        XCTAssertEqual(history.count, 2)
        guard case let .bean(first) = history[0], case let .bean(second) = history[1] else {
            return XCTFail("兩條都該是番茄")
        }
        XCTAssertEqual(first.god, .wisdom)
        XCTAssertEqual(first.minutes, 60)
        XCTAssertEqual(first.doing, "")
        XCTAssertEqual(second.god, .forge)
        XCTAssertEqual(second.time, early.keptAt)
        XCTAssertEqual(WordsTribe.history(history[0]), "智慧之神收到 1 小時")
        XCTAssertEqual(WordsTribe.history(history[1]), "鍛造之神收到 25 分：寫第三節")
    }

    func test最多三十條留最新的() {
        let state = TribeSample.oneDay((0 ..< 35).map { November.bean(3, 0, $0 * 10, len: 5) })
        let history = TribeSample.shot(state).history
        XCTAssertEqual(history.count, TribeRule.historyMax)
        XCTAssertEqual(history.first?.time, November.bean(3, 0, 340, len: 5).keptAt)
        XCTAssertEqual(history.map(\.time), history.map(\.time).sorted(by: >))
        XCTAssertEqual(Set(history.map(\.id)).count, TribeRule.historyMax)
    }

    func test到了新時代寫在讓它到達的那顆上面() {
        let state = TribeSample.daily(4, len: 300)
        let history = TribeSample.shot(state).history
        let crossing = November.bean(4, 8, 0, len: 300).keptAt
        XCTAssertEqual(history.count, 5)
        XCTAssertEqual(history[0], .era(.farming, time: crossing))
        XCTAssertEqual(history[1].time, crossing)
        XCTAssertEqual(WordsTribe.history(history[0]), "部落進了農耕時代")
    }

    func test一顆跨過兩個門檻兩個時代都寫() {
        let state = TribeSample.oneDay([November.bean(3, 0, 0, len: 4800)])
        let eras = TribeSample.shot(state).history.prefix(2)
        XCTAssertEqual(eras.map(\.id), ["era-2", "era-1"])
    }

    func test蓋好的建築照時刻排進去() {
        let state = TribeSample.daily(2, len: 300)
        let between = Moment.local(2026, 11, 1, 20)
        let after = Moment.local(2026, 11, 5, 9)
        let shot = Tribe.snapshot(
            state,
            built: ["t1": 2],
            builtAt: ["t1": [between, after]],
            now: TribeSample.now
        )
        XCTAssertEqual(shot.history.map(\.id).first, "built-t1-2")
        XCTAssertEqual(shot.history.map(\.id)[2], "built-t1-1")
        guard case let .built(raise) = shot.history[2] else {
            return XCTFail("第三條該是蓋好的那一棟")
        }
        XCTAssertEqual(raise.god, .earth)
        XCTAssertEqual(raise.tier, 1)
        XCTAssertEqual(raise.time, between)
        XCTAssertEqual(WordsTribe.history(shot.history[2]), "部落有了農田")
        XCTAssertEqual(WordsTribe.history(shot.history[0]), "部落有了水井")
    }
}
