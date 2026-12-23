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

    private func order(_ text: String) -> TripOrder {
        TripTrail.order(text) ?? TripOrder(legs: [])
    }

    // MARK: 誰贏

    func test出門紀錄聯集同一顆字串小的贏() {
        let (north, east, south) = (order("0,-1|river-1|"), order("1,0||w"), order("0,1||"))
        let one = TripSheet(orders: ["r1": east, "r2": south])
        let two = TripSheet(orders: ["r1": north, "r3": south])
        XCTAssertEqual(both(one, two).orders, ["r1": north, "r2": south, "r3": south])
    }

    func test地圖先出門的贏一樣早種子小的贏() {
        let early = TripSheet(land: LandSeed(seed: 9, time: base))
        let late = TripSheet(land: LandSeed(seed: 1, time: base + 1))
        let same = TripSheet(land: LandSeed(seed: 8, time: base + 0.5))
        XCTAssertEqual(both(early, late).land, early.land)
        XCTAssertEqual(both(early, same).land, LandSeed(seed: 8, time: base))
        XCTAssertEqual(both(TripSheet(), late).land, late.land)
    }

    func test湊成的聯集取早的時刻() {
        let one = TripSheet(mixes: ["jam": base + 5, "wheel": base])
        let two = TripSheet(mixes: ["jam": base, "將來的": base, "later": base])
        XCTAssertEqual(both(one, two).mixes, ["jam": base, "wheel": base, "later": base])
    }

    func test答案早的贏一樣早選項小的贏() {
        let one = TripSheet(answers: [
            1: TripAnswer(pick: 0, time: base + 5),
            2: TripAnswer(pick: 1, time: base),
        ])
        let two = TripSheet(answers: [
            1: TripAnswer(pick: 1, time: base),
            2: TripAnswer(pick: 0, time: base),
        ])
        let made = both(one, two)
        XCTAssertEqual(made.answers[1], TripAnswer(pick: 1, time: base))
        XCTAssertEqual(made.answers[2], TripAnswer(pick: 0, time: base))
        // 兩台各選了不同的：早的算數，第二題拿到的是剩下那樣
        let items: [TripItem] = [.keep(.jar), .keep(.blade)]
        XCTAssertEqual(TripAsk.gains(made.answers).keeps.map(\.item), items)
    }

    /// 排好的跟著紀錄走：合過去、合回來、再合一次，走開的都是同一格。
    /// 兩台走到同一格、抽到同一樣，早收下的算數，兩台看到的一樣。
    func test兩台合起來看到的一樣() {
        let beans = ["r1", "r2"].enumerated().map { index, id in
            SyncSample.bean(id, at: base + Double(index))
        }
        let state = SyncSample.state(["2026-11-24": DayRecord(beans: beans)])
        let land = LandSeed(seed: 7, time: base)
        let mine = TripSheet(land: land, orders: ["r1": order("0,-1|river-1|")])
        let theirs = TripSheet(land: land, orders: ["r2": order("0,-1;1,0|river-1|")])
        let shots = [merged(mine, theirs), merged(theirs, mine)].map { sheet in
            Trip.snapshot(state, sheet: sheet, plots: [:], draft: 1, target: nil, now: base)
        }
        XCTAssertEqual(shots[0], shots[1])
        XCTAssertEqual(shots[0].last?.end, .walked([]))
        XCTAssertEqual(shots[0].open.count, 1)
        XCTAssertEqual(shots[0].found, [TripRule.starters[0]: base])
    }

    // MARK: 清理

    func test不認得的丟掉時刻取整毫秒() {
        let long = String(repeating: "r", count: TripRule.orderIdChars + 1)
        let good = order("0,-1||")
        let raw = TripSheet(
            land: LandSeed(seed: 7, time: base + 0.4),
            orders: ["r1": good, "": good, long: good, "番茄": good],
            answers: [
                0: TripAnswer(pick: 0, time: base),
                1: TripAnswer(pick: 0, time: base + 0.7),
                2: TripAnswer(pick: 2, time: base),
                3: TripAnswer(pick: 0, time: .nan),
                4: TripAnswer(pick: 0, time: 5e12),
                13: TripAnswer(pick: 0, time: base),
            ],
            mixes: ["jam": base + 0.2, "later": base, "wheel": .nan, "boat": -1, "": base]
        )
        let clean = TripSheet(
            land: LandSeed(seed: 7, time: base),
            orders: ["r1": good],
            answers: [1: TripAnswer(pick: 0, time: base)],
            mixes: ["jam": base, "later": base]
        )
        XCTAssertEqual(TripJoin.settled(raw), clean)
        XCTAssertEqual(TripJoin.merged(raw, []), clean)
        XCTAssertEqual(TripJoin.settled(clean), clean)
        XCTAssertNil(TripJoin.settled(TripSheet(land: LandSeed(seed: 7, time: .infinity))).land)
    }

    func test步數座標抽到的不對就丟那一筆還沒做的地區留著() {
        let home = LandSpot.home
        let odd = [
            TripOrder(legs: [], gift: TripFind(place: .river, number: 1)),
            TripOrder(legs: [], team: home),
            TripOrder(legs: [[home]], haul: -1),
            TripOrder(legs: [[home]], haul: CrewRule.haulMax + 1),
            TripOrder(legs: [[home]], team: LandSpot(x: 0, y: -201)),
            TripOrder(legs: [[]]),
            TripOrder(legs: [[home, home, home]]),
            TripOrder(legs: Array(repeating: [home], count: LandRule.legsMax + 1)),
            TripOrder(legs: [[LandSpot(x: 201, y: 0)]]),
            TripOrder(legs: [[LandSpot(x: 0, y: Int.min)]]),
            TripOrder(legs: [[home]], gift: TripFind(place: .river, number: 9)),
        ]
        for order in odd {
            XCTAssertTrue(TripJoin.settled(TripSheet(orders: ["r1": order])).orders.isEmpty)
        }
        let far = TripSheet(orders: ["r1": order("6,0;200,-200|mountain-8|w")])
        XCTAssertEqual(TripJoin.settled(far), far)
        // 沒有要走的：只搬東西
        let idle = TripSheet(orders: ["r1": TripOrder(legs: [], haul: CrewRule.haulMax)])
        XCTAssertEqual(TripJoin.settled(idle), idle)
    }

    func test出門紀錄超過上限丟編號小的怎麼合都一樣() {
        let count = TripRule.ordersMax * 3 / 4
        let sheets = [0, 1500, 4000].map { from -> TripSheet in
            let ids = (from ..< from + count).map { "r\(100_000 + $0)" }
            let trip = order("0,\(from % 5)||")
            return TripSheet(orders: Dictionary(uniqueKeysWithValues: ids.map { ($0, trip) }))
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
        let texts = ["0,-1||", "0,-1|river-1|wf|5|3,4", "||||5|", "1,0;2,0+3,0||", "300,0||"]
        let orders = texts.map { order($0) }
        if dice.pick([true, false]) {
            let time = base + dice.pick([0, 0.5, 1, Double.nan])
            made.land = LandSeed(seed: dice.pick([1, 2]), time: time)
        }
        for id in ["r1", "r2", "r3", ""] {
            guard dice.pick([true, false]) else { continue }
            made.orders[id] = dice.pick(orders)
        }
        for id in 1 ... 4 {
            guard dice.pick([true, false]) else { continue }
            let time = base + dice.pick([0, 0.5, 1, Double.nan])
            made.answers[id] = TripAnswer(pick: dice.pick([0, 1, 1, 2]), time: time)
        }
        for id in ["jam", "wheel", "later", ""] {
            guard dice.pick([true, false]) else { continue }
            made.mixes[id] = base + dice.pick([0, 0.5, 1, Double.nan])
        }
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
