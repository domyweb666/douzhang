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

/// 測試用的一串番茄：一顆接一顆往下排，順便記以前出門的那一趟。
struct TripTrail {
    static let day = Sample.key(3)
    /// 每一筆隔十分鐘，全部放在 11 月 3 日
    static let begin = Moment.local(2026, 11, 3, 9)

    var state = Store.blank()
    var sheet = TripSheet()
    var now = Moment.local(2026, 11, 3, 23)
    private(set) var time = TripTrail.begin
    private var count = 0

    var hauled: [String: Int] {
        Trip.hauled(state, sheet: sheet)
    }

    /// 收下一顆。order 照存檔的寫法給；不給就是沒有記出門。
    mutating func keep(_ minutes: Double, _ order: String? = nil) {
        var bean = SyncSample.bean(step(order), at: time)
        bean.len = minutes
        state.days[TripTrail.day, default: DayRecord()].beans.append(bean)
    }

    /// 作廢一顆。
    mutating func void(_ minute: Int, _ order: String) {
        var entry = SyncSample.voided(step(order), at: time)
        entry.minute = minute
        state.days[TripTrail.day, default: DayRecord()].voids.append(entry)
    }

    /// 刪掉第幾顆收下的（0 起）。
    mutating func erase(_ index: Int) {
        state.days[TripTrail.day]?.beans.remove(at: index)
    }

    /// 只寫走法、抽到的、記號三段的，後面兩段（搬幾份、隊伍）補空的。
    static func order(_ text: String) -> TripOrder? {
        let bars = text.filter { $0 == "|" }.count
        return TripWire.order(bars == 2 ? text + "||" : text)
    }

    private mutating func step(_ order: String?) -> String {
        count += 1
        time = TripTrail.begin + Double(count) * 10 * Moment.minute
        let id = "r\(1000 + count)"
        sheet.orders[id] = order.flatMap { TripTrail.order($0) }
        return id
    }
}

/// 以前多搬回來的物資，與發現的編號。
final class TripTests: XCTestCase {
    func test搬的不超過那顆換到的進那顆的標籤() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|||5|")
        XCTAssertEqual(trail.hauled, ["t1": 5])
        trail.keep(10, "1,-1|||20|")
        XCTAssertEqual(trail.hauled, ["t1": 15])
        let stock = TribeLand.stocks(trail.state, plots: [:], hauled: trail.hauled).first
        XCTAssertEqual(stock?.balance, 25 + 10 + 15)
        // 刪掉那顆：搬回來的也跟著不見
        trail.erase(0)
        XCTAssertEqual(trail.hauled, ["t1": 10])
    }

    func test超過每日上限的紮營的作廢的沒有() {
        var trail = TripTrail()
        trail.keep(5, "0,-1|||5|")
        trail.void(8, "0,-1|||5|")
        XCTAssertTrue(trail.hauled.isEmpty)
        trail.keep(600)
        trail.keep(25, "0,-1|||5|")
        XCTAssertTrue(trail.hauled.isEmpty)
    }

    /// 紮營與作廢的分鐘留到下一趟：兩趟都不到十分鐘，加起來夠了，後面那趟就算。
    func test不到十分鐘的留到下一趟只用一次() {
        var trail = TripTrail()
        trail.keep(6, "0,-1|||5|")
        trail.keep(6, "0,-1|||5|")
        XCTAssertEqual(trail.hauled, ["t1": 5])
        trail.keep(6, "0,-1|||5|")
        XCTAssertEqual(trail.hauled, ["t1": 5])
        trail.void(4, "0,-1|||5|")
        trail.keep(.nan, "0,-1|||5|")
        XCTAssertEqual(trail.hauled, ["t1": 5])
    }

    func test沒有地方走的那趟照樣搬() {
        var trail = TripTrail()
        trail.keep(25, "|||5|")
        XCTAssertEqual(trail.hauled, ["t1": 5])
    }

    /// 不到五分鐘停掉的沒有任何紀錄，只剩一筆對不到的出門；沒記出門的那顆也不算。
    func test對不到番茄的出門紀錄不算() {
        var trail = TripTrail()
        trail.sheet.orders["r9"] = TripTrail.order("1,0|river-1||5|")
        trail.keep(25)
        XCTAssertTrue(trail.hauled.isEmpty)
    }

    func test編號來回一樣而且不重複() {
        XCTAssertEqual(TripFind.all.count, 24)
        XCTAssertEqual(TripRule.finds.count, 24)
        for find in TripFind.all {
            XCTAssertEqual(TripRule.finds[find.id], find)
        }
        for odd in ["river-0", "river-9", "river-01", "river-bare-1"] {
            XCTAssertNil(TripRule.finds[odd], odd)
        }
    }

    /// 舊使用者的紀錄還是一直多：每次資料變了都要重算，不能慢。
    func test四千筆重算不慢() {
        var trail = TripTrail()
        for _ in 0 ..< TripRule.ordersMax {
            trail.keep(25, "0,-1|||5|")
        }
        XCTAssertEqual(trail.sheet.orders.count, TripRule.ordersMax)
        let begin = Date()
        XCTAssertFalse(trail.hauled.isEmpty)
        // 測試是沒最佳化的版本；這裡擋的是慢了好幾十倍
        XCTAssertLessThan(Date().timeIntervalSince(begin), 0.5)
    }
}
