@testable import Douzhang
import XCTest

/// 點房子看是哪幾顆番茄蓋的：同一個標籤先進先出，番茄照收下的先後、地塊照動工的先後。
final class TribeSourceTests: XCTestCase {
    /// 11 月 3 日同一個標籤的幾顆，從九點起一小時一顆。
    private func beans(_ count: Int, len: Double, typeId: String = "t1") -> [Bean] {
        (0 ..< count).map { November.bean(3, 9 + $0, 0, len: len, typeId: typeId) }
    }

    /// 地上的一樣東西；paid 不給就是付滿的。order 越大越晚動工。
    private func plot(
        _ typeId: String,
        tier: Int,
        paid: Int? = nil,
        order: Int = 0
    ) -> TribePlot {
        var made = TribeSample.plot(typeId, tier: tier, paid: paid)
        made.startedAt = TribeSample.now + Double(order) * Moment.minute
        return made
    }

    private func keys(_ beans: [Bean]) -> [String] {
        beans.map { Tribe.key(of: $0) }
    }

    func test空地與範圍外回空的() {
        let state = TribeSample.oneDay(beans(1, len: 25))
        XCTAssertEqual(TribeLand.sources(state, plots: [:], at: 0), [])
        let plots = [0: plot("t1", tier: 1, paid: 25)]
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 1), [])
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: -1), [])
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 99), [])
        // 一顆番茄都沒有
        XCTAssertEqual(TribeLand.sources(Store.blank(), plots: plots, at: 0), [])
    }

    func test兩顆蓋一個小東西兩顆都列新的在前() {
        var made = beans(2, len: 25)
        made[1].id = "r42"
        made[1].doing = "寫企劃"
        let state = TribeSample.oneDay(made)
        let found = TribeLand.sources(state, plots: [0: plot("t1", tier: 0)], at: 0)
        XCTAssertEqual(found.map(\.key), ["r42", Store.recordId(made[0].keptAt)])
        XCTAssertEqual(found.map(\.id), found.map(\.key))
        XCTAssertEqual(found.map(\.amount), [25, 25])
        XCTAssertEqual(found.map(\.minutes), [25, 25])
        XCTAssertEqual(found.map(\.doing), ["寫企劃", ""])
        let name = Machine.typeOf(state, "t1").name
        XCTAssertEqual(found.map(\.tagName), [name, name])
        XCTAssertEqual(found.map(\.time), [made[1].keptAt, made[0].keptAt])
    }

    func test小東西與大房子照動工先後各佔一段() {
        let made = beans(3, len: 30)
        let state = TribeSample.oneDay(made)
        // 先動工的小東西故意放在後面的地塊：看的是動工時刻，不是第幾塊
        let plots = [
            2: plot("t1", tier: 1, paid: 40, order: 1),
            7: plot("t1", tier: 0, order: 0),
        ]
        let small = TribeLand.sources(state, plots: plots, at: 7)
        XCTAssertEqual(small.map(\.key), keys([made[1], made[0]]))
        XCTAssertEqual(small.map(\.amount), [20, 30])
        let house = TribeLand.sources(state, plots: plots, at: 2)
        XCTAssertEqual(house.map(\.key), keys([made[2], made[1]]))
        XCTAssertEqual(house.map(\.amount), [30, 10])
    }

    func test兩個標籤互不相干() {
        let mine = beans(2, len: 25)
        let work = [
            November.bean(3, 9, 30, len: 25, typeId: "t2"),
            November.bean(3, 13, 0, len: 25, typeId: "t2"),
        ]
        let state = TribeSample.oneDay(mine + work)
        let plots = [0: plot("t1", tier: 0), 1: plot("t2", tier: 0)]
        let first = TribeLand.sources(state, plots: plots, at: 0)
        XCTAssertEqual(first.map(\.key), keys([mine[1], mine[0]]))
        XCTAssertEqual(first.map(\.amount), [25, 25])
        let second = TribeLand.sources(state, plots: plots, at: 1)
        XCTAssertEqual(second.map(\.key), keys([work[1], work[0]]))
        XCTAssertEqual(second.map(\.amount), [25, 25])
    }

    func test超過每日上限拿零份的那顆不列() {
        // 3 日先收一顆 600 分把當天領完，之後那顆工作一份都沒有
        let none = November.bean(3, 12, 0, len: 25, typeId: "t2")
        var state = TribeSample.oneDay([November.bean(3, 0, 0, len: 600), none])
        let later = [
            November.bean(4, 9, 0, len: 25, typeId: "t2"),
            November.bean(4, 10, 0, len: 25, typeId: "t2"),
        ]
        state.days[Sample.key(4)] = DayRecord(beans: later, voids: [])
        let found = TribeLand.sources(state, plots: [0: plot("t2", tier: 0)], at: 0)
        XCTAssertEqual(found.map(\.key), keys([later[1], later[0]]))
        XCTAssertEqual(found.map(\.amount), [25, 25])
    }

    func test紀錄變少時排後面的那塊回空的() {
        // 已花 100＋100，累計只剩 100
        let state = TribeSample.have(["t2": 100])
        let plots = [
            0: plot("t2", tier: 1, order: 0),
            1: plot("t2", tier: 2, paid: 100, order: 1),
        ]
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 0).map(\.amount), [100])
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 1), [])
    }

    func test動工時刻一樣時照第幾塊地() {
        let made = beans(4, len: 25)
        let state = TribeSample.oneDay(made)
        let plots = [5: plot("t1", tier: 0), 2: plot("t1", tier: 0)]
        let front = TribeLand.sources(state, plots: plots, at: 2)
        XCTAssertEqual(front.map(\.key), keys([made[1], made[0]]))
        let back = TribeLand.sources(state, plots: plots, at: 5)
        XCTAssertEqual(back.map(\.key), keys([made[3], made[2]]))
    }

    func test半份的照整份分() {
        // 當天滿 360 分之後每分鐘半份：99.5 分是 49.75 份，99 分是 49.5 份
        let full = November.bean(3, 0, 0, len: 360)
        let half = SackSample.quiet(November.bean(3, 12, 0, len: 99.5, typeId: "t2"))
        var state = TribeSample.oneDay([full, half])
        state.days[Sample.key(4)] = November.day(November.bean(4, 9, 0, len: 25, typeId: "t2"))
        let plots = [0: plot("t2", tier: 0)]
        // 一趟照整份分（49.75 份進倉庫 49 份），隔天那顆補 1 份
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 0).map(\.amount), [1, 49])
        var shorter = half
        shorter.len = 99
        state.days[Sample.key(3)] = DayRecord(beans: [full, shorter], voids: [])
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 0).map(\.amount), [1, 49])
    }

    func test標籤刪掉了照樣算得出來() {
        var state = TribeSample.oneDay(beans(2, len: 25, typeId: "t5"))
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        let found = TribeLand.sources(state, plots: [0: plot("t5", tier: 0)], at: 0)
        XCTAssertEqual(found.map(\.amount), [25, 25])
    }

    func test先後照日期那一格走回傳照時刻排() {
        // 放在 3 日那一格的這顆，收下的時刻反而比 4 日那一格的晚（換時區才會有）
        let late = November.bean(4, 1, 0, len: 30)
        let early = November.bean(3, 23, 0, len: 30)
        var state = TribeSample.oneDay([late])
        state.days[Sample.key(4)] = November.day(early)
        // 先進先出照日期鍵：3 日那格的先用完 30，4 日那格的用 20；列出來照時刻，晚的在前
        let found = TribeLand.sources(state, plots: [0: plot("t1", tier: 0)], at: 0)
        XCTAssertEqual(found.map(\.key), keys([late, early]))
        XCTAssertEqual(found.map(\.amount), [30, 20])
    }

    /// 開包多帶的算進那一趟佔的長度：不漏、加起來不超過那一棟付的。
    func test開包多帶的算進那一趟() {
        let made = SackSample.hourly("CBAS", from: 6)
        let state = TribeSample.oneDay(made)
        // 25、30、38、50：一共 143 份
        XCTAssertEqual(Tribe.earned(state)["t1"], 143)
        let plots = [0: plot("t1", tier: 0), 1: plot("t1", tier: 1, paid: 93, order: 1)]
        let small = TribeLand.sources(state, plots: plots, at: 0)
        XCTAssertEqual(small.map(\.key), keys([made[1], made[0]]))
        XCTAssertEqual(small.map(\.amount), [25, 25])
        let house = TribeLand.sources(state, plots: plots, at: 1)
        XCTAssertEqual(house.map(\.key), keys([made[3], made[2], made[1]]))
        XCTAssertEqual(house.map(\.amount), [50, 38, 5])
    }

    func test壞資料不當掉() {
        var made = beans(2, len: 25)
        made[0].len = .nan
        let state = TribeSample.oneDay(made)
        var broken = plot("t1", tier: 0)
        broken.paid = -5
        broken.startedAt = .nan
        let plots = [0: broken, 1: plot("t1", tier: 0)]
        // 付了負的份數：那一段是空的
        XCTAssertEqual(TribeLand.sources(state, plots: plots, at: 0), [])
        let found = TribeLand.sources(state, plots: plots, at: 1)
        XCTAssertLessThanOrEqual(found.map(\.amount).reduce(0, +), TribeRule.smallCost)
    }
}
