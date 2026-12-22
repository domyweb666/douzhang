@testable import Douzhang
import XCTest

/// 幾台的出門紀錄合成一份：每一種撞在一起時誰贏、清理、合併三定律。
final class TripJoinTests: XCTestCase {
    private let base = TribeSample.now
    private let rounds = 400

    private func merged(_ one: TripSheet, _ two: TripSheet) -> TripSheet {
        TripJoin.merged(one, [two])
    }

    /// 兩邊各當一次本機，結果要一樣。
    private func both(_ one: TripSheet, _ two: TripSheet) -> TripSheet {
        let made = merged(one, two)
        XCTAssertEqual(made, merged(two, one))
        return made
    }

    // MARK: 誰贏

    func test出門紀錄聯集同一顆字串小的贏() {
        let one = TripSheet(orders: ["r1": "river-1", "r2": "forest-1"])
        let two = TripSheet(orders: ["r1": "forest-2", "r3": "river-8"])
        XCTAssertEqual(
            both(one, two).orders,
            ["r1": "forest-2", "r2": "forest-1", "r3": "river-8"]
        )
    }

    func test答案早的贏一樣早選項小的贏() {
        let one = TripSheet(answers: [
            1: TripAnswer(pick: 0, at: base + 5),
            2: TripAnswer(pick: 1, at: base),
        ])
        let two = TripSheet(answers: [
            1: TripAnswer(pick: 1, at: base),
            2: TripAnswer(pick: 0, at: base),
        ])
        let made = both(one, two)
        XCTAssertEqual(made.answers[1], TripAnswer(pick: 1, at: base))
        XCTAssertEqual(made.answers[2], TripAnswer(pick: 0, at: base))
        // 兩台各選了不同的：早的算數，只會有一樣
        XCTAssertEqual(TripAsk.gains(made.answers).keeps, [.jar])
    }

    func test擺出來的晚的整排贏一樣晚字小的贏() {
        let old = TripSheet(shelf: ["river-1", "keep-drum"], shelfAt: base)
        let new = TripSheet(shelf: ["forest-1"], shelfAt: base + 1)
        XCTAssertEqual(both(old, new).shelf, ["forest-1"])
        // 全部收起來也是一種樣子
        let none = TripSheet(shelf: [], shelfAt: base + 2)
        XCTAssertEqual(both(new, none), none)
        let same = TripSheet(shelf: ["forest-5"], shelfAt: base + 1)
        XCTAssertEqual(both(new, same).shelf, ["forest-1"])
    }

    /// 出發時抽好的跟著紀錄走：合過去、合回來、再合一次，帶回來的都是同一樣。
    func test抽好的合併後不變() {
        let state = SyncSample.state("2026-11-24", SyncSample.bean("r1", at: base))
        let mine = TripSheet(orders: ["r1": "river-3"])
        let theirs = TripSheet(orders: ["r2": "river-4"], shelfAt: base)
        let made = both(mine, theirs)
        XCTAssertEqual(made.orders["r1"], "river-3")
        XCTAssertEqual(merged(made, mine), made)
        let shots = [mine, made].map { sheet in
            Trip.snapshot(state, sheet: sheet, plots: [:], chosen: nil, now: base)
        }
        XCTAssertEqual(shots[0].last?.end, shots[1].last?.end)
        XCTAssertNotNil(shots[0].last?.end)
    }

    // MARK: 清理

    func test不認得的丟掉時刻取整毫秒() {
        let long = String(repeating: "r", count: TripRule.orderIdChars + 1)
        let raw = TripSheet(
            orders: [
                "r1": "river-1",
                "r2": "sea-1",
                "": "river-1",
                long: "river-1",
                "番茄": "river-1",
            ],
            answers: [
                0: TripAnswer(pick: 0, at: base),
                1: TripAnswer(pick: 0, at: base + 0.7),
                2: TripAnswer(pick: 2, at: base),
                3: TripAnswer(pick: 0, at: .nan),
                4: TripAnswer(pick: 0, at: 5e12),
                13: TripAnswer(pick: 0, at: base),
            ],
            shelf: ["keep-drum", "x", "keep-drum", "river-1"],
            shelfAt: base + 0.4
        )
        let clean = TripSheet(
            orders: ["r1": "river-1"],
            answers: [1: TripAnswer(pick: 0, at: base)],
            shelf: ["keep-drum", "river-1"],
            shelfAt: base
        )
        XCTAssertEqual(TripJoin.settled(raw), clean)
        XCTAssertEqual(TripJoin.merged(raw, []), clean)
        XCTAssertEqual(TripJoin.settled(clean), clean)
    }

    func test擺出來的最多六樣時刻不對整排不要() {
        let ids = TripFind.all.map(\.id)
        let full = TripJoin.settled(TripSheet(shelf: ids, shelfAt: base))
        XCTAssertEqual(full.shelf, Array(ids.prefix(TripRule.shelfMax)))
        for time in [Double.nan, .infinity, -1, 1e300] {
            let odd = TripJoin.settled(TripSheet(shelf: ids, shelfAt: time))
            XCTAssertTrue(odd.isEmpty)
        }
    }

    func test出門紀錄超過上限丟編號小的怎麼合都一樣() {
        let count = TripRule.ordersMax * 3 / 4
        let sheets = [0, 1500, 4000].map { from -> TripSheet in
            let ids = (from ..< from + count).map { "r\(100_000 + $0)" }
            let find = TripFind.all[from % TripFind.all.count].id
            return TripSheet(orders: Dictionary(uniqueKeysWithValues: ids.map { ($0, find) }))
        }
        let left = merged(merged(sheets[0], sheets[1]), sheets[2])
        XCTAssertEqual(left.orders.count, TripRule.ordersMax)
        XCTAssertEqual(left.orders.keys.max(), "r106999")
        XCTAssertEqual(left.orders.keys.min(), "r103000")
        XCTAssertEqual(left, merged(sheets[0], merged(sheets[1], sheets[2])))
        XCTAssertEqual(left, TripJoin.merged(sheets[2], [sheets[0], sheets[1]]))
        XCTAssertEqual(left, merged(left, sheets[0]))
    }

    // MARK: 三定律

    /// 沒整理過的一份，會有壞的、帶小數的；時刻與編號只有幾種，才常常撞在一起。
    private func sheet(_ dice: inout TripDice) -> TripSheet {
        var made = TripSheet()
        let finds = ["river-1", "forest-8", "mountain-2", "sea-1"]
        for id in ["r1", "r2", "r3", ""] {
            guard dice.pick([true, false]) else { continue }
            made.orders[id] = dice.pick(finds)
        }
        for id in 1 ... 4 {
            guard dice.pick([true, false]) else { continue }
            let time = base + dice.pick([0, 0.5, 1, Double.nan])
            made.answers[id] = TripAnswer(pick: dice.pick([0, 1, 1, 2]), at: time)
        }
        let items = ["river-1", "keep-drum", "keep-bone", "x"]
        made.shelf = (0 ..< dice.pick([0, 1, 3])).map { _ in dice.pick(items) }
        made.shelfAt = dice.pick([0, base, base + 0.5, base + 1, -1])
        return made
    }

    func test交換結合冪等() {
        var dice = TripDice(seed: 21)
        for round in 0 ..< rounds {
            let one = sheet(&dice)
            let two = sheet(&dice)
            let three = sheet(&dice)
            let pair = merged(one, two)
            XCTAssertEqual(pair, merged(two, one), "第 \(round) 輪")
            let left = merged(pair, three)
            XCTAssertEqual(left, merged(one, merged(two, three)), "第 \(round) 輪")
            XCTAssertEqual(left, TripJoin.merged(three, [two, one]), "第 \(round) 輪")
            XCTAssertEqual(merged(one, one), TripJoin.settled(one), "第 \(round) 輪")
            XCTAssertEqual(merged(pair, two), pair, "第 \(round) 輪")
            XCTAssertEqual(merged(pair, pair), pair, "第 \(round) 輪")
        }
    }
}
