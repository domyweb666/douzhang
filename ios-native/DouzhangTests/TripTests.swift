@testable import Douzhang
import XCTest

/// 固定種子的骰子（跟 TribeJoinLawsTests 同一個算法）：壞了才重現得出來。
struct TripDice: RandomNumberGenerator {
    var seed: UInt64

    mutating func next() -> UInt64 {
        seed &+= 0x9E37_79B9_7F4A_7C15
        var mix = seed
        mix = (mix ^ (mix >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mix = (mix ^ (mix >> 27)) &* 0x94D0_49BB_1331_11EB
        return mix ^ (mix >> 31)
    }

    mutating func pick<Value>(_ list: [Value]) -> Value {
        list[Int(next() % UInt64(list.count))]
    }
}

/// 測試用的一串番茄：一顆接一顆往下排，順便記出門。
/// 地圖固定用 7 號種子（LandAnswers 裡看得到整張）：家的北邊是腳印、東邊是腳印，
/// (2,0) 是沉船的船頭、(0,1) 是迷路的旅人、(-1,-2) 是圓得過頭的石頭。
struct TripTrail {
    static let day = Sample.key(3)
    /// 每一筆隔十分鐘，全部放在 11 月 3 日
    static let begin = Moment.local(2026, 11, 3, 9)

    var state = Store.blank()
    var sheet = TripSheet()
    var plots: [Int: TribePlot] = [:]
    var draft: UInt32 = 7
    var target: LandSpot?
    var now = Moment.local(2026, 11, 3, 23)
    private(set) var time = TripTrail.begin
    private var count = 0

    var shot: TripSnapshot {
        Trip.snapshot(state, sheet: sheet, plots: plots, draft: draft, target: target, now: now)
    }

    var end: TripEnd? {
        shot.last?.end
    }

    /// 最後一趟走開的格子。
    var stops: [LandStop] {
        guard case let .walked(stops) = end else { return [] }
        return stops
    }

    /// 收下一顆。order 照存檔的寫法給；不給就是沒有記出門。
    mutating func keep(_ minutes: Double, flow: Double = 0, _ order: String? = nil) {
        keep(minutes, flow: flow, order: order.flatMap { TripTrail.order($0) })
    }

    mutating func keep(_ minutes: Double, flow: Double = 0, order: TripOrder?) {
        var bean = SyncSample.bean(step(order), at: time)
        bean.len = minutes
        bean.flow = flow
        state.days[TripTrail.day, default: DayRecord()].beans.append(bean)
    }

    /// 只寫走法、抽到的、記號三段的，後面兩段（搬幾份、隊伍）補空的。
    static func order(_ text: String) -> TripOrder? {
        let bars = text.filter { $0 == "|" }.count
        return TripWire.order(bars == 2 ? text + "||" : text)
    }

    /// 作廢一顆。
    mutating func void(_ minute: Int, _ order: String) {
        var entry = SyncSample.voided(step(TripTrail.order(order)), at: time)
        entry.minute = minute
        state.days[TripTrail.day, default: DayRecord()].voids.append(entry)
    }

    func plan(_ dice: inout TripDice) -> TripOrder? {
        Trip.depart(
            state,
            sheet: sheet,
            plots: plots,
            draft: draft,
            target: target,
            using: &dice
        )
    }

    /// 地上放這麼多個小東西。
    mutating func build(smalls: Int) {
        plots = [:]
        for index in 0 ..< smalls {
            plots[index] = TribeSample.plot("t1", tier: 0)
        }
    }

    private mutating func step(_ order: TripOrder?) -> String {
        count += 1
        time = TripTrail.begin + Double(count) * 10 * Moment.minute
        let id = "r\(1000 + count)"
        sheet.orders[id] = order
        return id
    }
}

/// 最後收下的那顆、人數、編號對不對得回來。
final class TripTests: XCTestCase {
    func test沒有出門紀錄的那顆是空的() {
        var trail = TripTrail()
        XCTAssertNil(trail.shot.last)
        XCTAssertEqual(trail.shot.items, [.fire])
        trail.keep(25)
        XCTAssertEqual(trail.shot.last?.key, "r1001")
        XCTAssertEqual(trail.shot.last?.time, trail.time)
        XCTAssertNil(trail.end)
        XCTAssertTrue(trail.shot.open.isEmpty)
        XCTAssertNil(trail.shot.ask)
    }

    /// 不到五分鐘停掉的沒有任何紀錄，只剩一筆對不到的出門。
    func test對不到番茄的出門紀錄不算() {
        var trail = TripTrail()
        trail.sheet.orders["r9"] = TripTrail.order("1,0|river-1|")
        XCTAssertTrue(trail.shot.open.isEmpty)
        XCTAssertEqual(trail.shot.trips, 0)
        XCTAssertNil(trail.shot.last)
    }

    func test人數是房子加提問加湊出來的不設上限() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.people, 1)
        trail.build(smalls: 3)
        for tier in 1 ... 5 {
            trail.plots[tier + 5] = TribeSample.plot("t3", tier: tier)
        }
        // 還在蓋的不算
        trail.plots[20] = TribeSample.plot("t4", tier: 1, paid: 60)
        XCTAssertEqual(trail.shot.people, 1 + 1 + 15)
        trail.sheet.answers = [
            2: TripAnswer(pick: 0, time: trail.now),
            3: TripAnswer(pick: 0, time: trail.now),
        ]
        XCTAssertEqual(trail.shot.people, 19)
        trail.keep(25, "0,1||")
        trail.sheet.mixes = ["guest": trail.now]
        XCTAssertEqual(trail.shot.people, 20)
    }

    func test編號來回一樣而且不重複() {
        XCTAssertEqual(TripFind.all.count, 24)
        XCTAssertEqual(TripRule.finds.count, 24)
        XCTAssertEqual(LandMaker.fixed.count, 10)
        XCTAssertEqual(TripRule.loose.count, 14)
        XCTAssertTrue(TripRule.starters.allSatisfy { TripRule.loose.contains($0) })
        for find in TripFind.all {
            XCTAssertEqual(TripFind(id: find.id), find)
            XCTAssertEqual(TripRule.finds[find.id], find)
        }
        for odd in ["river-0", "river-9", "river-01", "river-bare-1"] {
            XCTAssertNil(TripFind(id: odd), odd)
        }
    }

    func test手上的東西照拿到的先後剛到手的另外算() {
        var trail = TripTrail()
        trail.keep(25, "0,1||")
        trail.sheet.mixes = ["guest": trail.time + 1]
        let first: [TripItem] = [.find(LandMaker.traveler), .made(.guest)]
        XCTAssertEqual(trail.shot.items, [.fire] + first)
        XCTAssertEqual(trail.shot.fresh, Set(first))
        trail.keep(25, "0,-1|river-1|")
        trail.sheet.answers = [1: TripAnswer(pick: 0, time: trail.time + 1)]
        let more: [TripItem] = [.find(TripRule.starters[0]), .keep(.blade)]
        XCTAssertEqual(trail.shot.items, [.fire] + first + more)
        XCTAssertEqual(trail.shot.fresh, Set(more))
    }

    /// 走完整張地圖的人紀錄還是一直多：每次資料變了都要重算，不能慢。
    func test四千筆重算不慢() {
        var trail = TripTrail()
        var dice = TripDice(seed: 3)
        for _ in 0 ..< TripRule.ordersMax {
            let spot = LandSpot(x: dice.pick(Array(-5 ... 5)), y: dice.pick(Array(-5 ... 5)))
            trail.keep(25, order: TripOrder(legs: [[spot]], gift: dice.pick(TripRule.loose)))
        }
        XCTAssertEqual(trail.sheet.orders.count, TripRule.ordersMax)
        let begin = Date()
        XCTAssertGreaterThan(trail.shot.open.count, 100)
        // 測試是沒最佳化的版本，手機上的 16 毫秒要另外量；這裡擋的是慢了好幾十倍
        XCTAssertLessThan(Date().timeIntervalSince(begin), 0.5)
    }
}
