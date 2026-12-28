@testable import Douzhang
import XCTest

/// 物資怎麼分、怎麼算（LL 規格 1.1、1.2、1.4、2.4 第 1、4、8 條）。
final class GroveHaulTests: XCTestCase {
    private let now = GroveSample.now

    private func spread(
        _ total: Int,
        _ typeId: String,
        _ loads: [GroveLoad]
    ) -> [TribeGoods: Int] {
        let found = Grove.spread(total, typeId: typeId, loads: loads)
        return Dictionary(uniqueKeysWithValues: found.map { ($0.0, $0.1) })
    }

    private func raw(_ state: AppState, _ sheet: TribeSheet) -> [TribeGoods: Int] {
        let land = GroveLand(plots: sheet.plots, tree: sheet.tree)
        return Grove.raw(
            Grove.trips(state, sacks: Tribe.sacks(state)),
            sheet: sheet,
            land: land
        )
    }

    // MARK: 分包（1.2）

    func test先裝缺多的裝不完進標籤原本那種() {
        let next = GroveNext(item: nil, how: .auto, lack: [.grain: 5, .wood: 20])
        XCTAssertEqual(next.loads, [GroveSample.load(.wood, 20), GroveSample.load(.grain, 5)])
        XCTAssertEqual(spread(12, "t2", next.loads), [.wood: 12])
        XCTAssertEqual(spread(23, "t2", next.loads), [.wood: 20, .grain: 3])
        XCTAssertEqual(spread(40, "t2", next.loads), [.wood: 20, .grain: 5, .stone: 15])
        XCTAssertEqual(spread(40, "t4", next.loads), [.wood: 35, .grain: 5])
        XCTAssertTrue(Grove.spread(0, typeId: "t2", loads: next.loads).isEmpty)
    }

    func test沒有下一樣不釘不缺都照標籤() {
        XCTAssertTrue(GroveNext(item: nil, how: .off).loads.isEmpty)
        XCTAssertEqual(spread(25, "t2", []), [.stone: 25])
        XCTAssertEqual(spread(25, "c1", []), [.clay: 25])
        let same = GroveNext(item: nil, how: .own, lack: [.clay: 7, .grain: 7]).loads
        XCTAssertEqual(same.map(\.goods), [.grain, .clay])
    }

    // MARK: 房子與以前的技術（1.4）

    private func trip(_ typeId: String, at time: Millis, isFirst: Bool = false) -> GroveTrip {
        GroveTrip(
            key: "r1",
            time: time,
            typeId: typeId,
            base: 25,
            extra: 0,
            isLong: true,
            isFirst: isFirst
        )
    }

    private func bonus(_ trip: GroveTrip, _ items: [String], _ tree: TreeLog = TreeLog()) -> Int {
        let found = items.enumerated().map { ($0.offset, GroveSample.plot($0.element, at: now)) }
        let land = GroveLand(plots: Dictionary(uniqueKeysWithValues: found), tree: tree)
        return Grove.bonuses([trip], land: land, tree: tree)[0]
    }

    func test節點與房子給的取一次時刻取早的() {
        let old = TreeSample.log([TreeSample.key("t2", .tech, 3)], time: now - 100)
        XCTAssertEqual(bonus(trip("t2", at: now), ["forge:4"], old), 3)
        XCTAssertEqual(bonus(trip("t2", at: now - 50), ["forge:4"], old), 3)
        // 以前學的只給那個標籤；房子給的不看標籤
        XCTAssertEqual(bonus(trip("t1", at: now - 50), ["forge:4"], old), 0)
        XCTAssertEqual(bonus(trip("t1", at: now), ["forge:4", "earth:4"], old), 6)
        let book = TreeSample.log([.join(.almanac)], time: now - 100)
        XCTAssertEqual(bonus(trip("t1", at: now, isFirst: true), ["stars:2"], book), 10)
        XCTAssertEqual(bonus(trip("t1", at: now - 50, isFirst: true), ["stars:2"], book), 10)
        XCTAssertEqual(bonus(trip("t1", at: now), ["stars:2"], book), 0)
    }

    func test不到十分鐘超過每日上限的沒有房子給的() {
        let state = TribeSample.oneDay([
            November.bean(3, 6, 0, len: 9),
            November.bean(3, 18, 0, len: 600),
            November.bean(3, 20, 0, len: 30),
        ])
        let trips = Grove.trips(state, sacks: SackHauls())
        XCTAssertEqual(trips.map(\.isLong), [false, true, false])
        XCTAssertEqual(trips.map(\.isFirst), [false, true, false])
        XCTAssertEqual(trips.map(\.base).reduce(0, +), 480)
    }

    /// 以前點過技術的人賺的不變少：每一趟都不比舊算法少。
    func test以前點過技術的人每一趟都不變少() {
        let keys = TreeSample.presets.flatMap { typeId in
            TreeRule.rows.map { TreeSample.key(typeId, .tech, $0) }
        }
        let tree = TreeSample.log(keys + [.join(.almanac)], time: 0)
        let state = TribeSample.daily(9, len: 45, typeId: "t2")
        let old = Tribe.bonus(state, tree: tree).byBean
        let trips = Grove.trips(state, sacks: SackHauls())
        let land = GroveLand(plots: [:], tree: tree)
        XCTAssertEqual(old.count, 9)
        for (trip, more) in zip(trips, Grove.bonuses(trips, land: land, tree: tree)) {
            XCTAssertEqual(more, old[trip.key] ?? 0)
        }
    }

    // MARK: 2.4

    /// 舊算法：一個標籤一份，負的當 0，再照物資相加。
    func test每一份舊檔每種物資都不比現在少() throws {
        let customs = ["t6"]
        let amounts = ["t1": 5600, "t2": 5600, "t3": 5600, "t4": 5600, "t5": 5600, "t6": 5600]
        let state = TreeSample.state(amounts, customs: customs)
        for (name, text) in GroveSaves.all {
            let sheet = try XCTUnwrap(GroveSample.phone(text), name)
            var was: [TribeGoods: Int] = [:]
            for stock in TribeLand.stocks(state, plots: sheet.plots, tree: sheet.tree) {
                was[stock.goods, default: 0] += stock.balance
            }
            let have = raw(state, sheet)
            for goods in TribeGoods.allCases {
                XCTAssertGreaterThanOrEqual(have[goods] ?? 0, was[goods] ?? 0, name)
            }
            let top = sheet.plots.values.map(\.tier).max() ?? 0
            let land = GroveLand(plots: sheet.plots, tree: sheet.tree)
            XCTAssertGreaterThanOrEqual(land.openRows, top, name)
        }
    }

    func test兩台各蓋同一樣另一棟的物資回來() {
        let one = TribeSheet(plots: [0: GroveSample.plot("earth:1")], marks: [0: now])
        let two = TribeSheet(plots: [5: GroveSample.plot("earth:1")], marks: [5: now + 10])
        let state = TribeSample.have(["t1": 200])
        let both = TribeJoin.merged(one, [two])
        XCTAssertEqual(both.plots.count, 1)
        XCTAssertEqual(raw(state, both), raw(state, one))
    }

    func test換物資新舊兩種寫法都算自訂換自訂不算() {
        var sheet = TribeSheet()
        sheet.tree.swaps = [
            "1": TreeSwap(from: "t2", into: "wood", gave: 20, got: 10),
            "2": TreeSwap(from: "c1", into: "c2", gave: 40, got: 20),
        ]
        let have = raw(TribeSample.have(["t2": 100]), sheet)
        XCTAssertEqual(have[.stone], 80)
        XCTAssertEqual(have[.wood], 10)
        XCTAssertEqual(have[.clay], 0)
    }

    /// 紀錄隨便、carry 隨便：六種加起來都是同一個數，也不比現在的少。
    func test隨機兩百份紀錄怎麼分總份數都一樣() {
        var random = SackTestRandom(seed: 28)
        for _ in 0 ..< 200 {
            var state = Store.blank()
            var sheet = TribeSheet()
            for day in 1 ... Int.random(in: 1 ... 6, using: &random) {
                let beans = (0 ..< Int.random(in: 1 ... 5, using: &random)).map { index in
                    SackSample.plain(
                        at: Moment.local(2026, 11, day, 6 + index * 3),
                        len: Double(Int.random(in: 1 ... 170, using: &random)),
                        typeId: ["t1", "t2", "t3", "t4", "t5"].randomElement(using: &random) ?? ""
                    )
                }
                state.days[Sample.key(day)] = DayRecord(beans: beans, voids: [])
                for bean in beans where Bool.random(using: &random) {
                    sheet.carry[bean.id] = TribeGoods.allCases.shuffled(using: &random)
                        .prefix(2).map { goods in
                            GroveSample.load(goods, Int.random(in: 1 ... 90, using: &random))
                        }
                }
            }
            let total = raw(state, sheet).values.reduce(0, +)
            XCTAssertEqual(total, raw(state, TribeSheet()).values.reduce(0, +))
            XCTAssertEqual(total, Tribe.earned(state).values.reduce(0, +))
        }
    }

    func test一萬趟每一趟都有分也算得夠快() {
        var state = Store.blank()
        var sheet = TribeSheet()
        for day in 0 ..< 1000 {
            let start = now + Double(day) * 24 * 60 * Moment.minute
            let beans = (0 ..< 10).map { index in
                SackSample.plain(at: start + Double(index * 60) * Moment.minute, len: 25)
            }
            state.days[String(format: "d%04d", day)] = DayRecord(beans: beans, voids: [])
            for bean in beans.prefix(5) {
                sheet.carry[bean.id] = [GroveSample.load(.wood, 9), GroveSample.load(.clay, 9)]
            }
        }
        let land = GroveLand(plots: [:], tree: TreeLog())
        let clock = ContinuousClock()
        let times = (0 ..< 5).map { _ in
            clock.measure {
                let trips = Grove.trips(state, sacks: SackHauls())
                let have = Grove.raw(trips, sheet: sheet, land: land)
                _ = Grove.shot(land: land, raw: have, pin: nil)
            }
        }
        XCTAssertLessThan(times.min() ?? .seconds(9), .milliseconds(200))
    }
}
