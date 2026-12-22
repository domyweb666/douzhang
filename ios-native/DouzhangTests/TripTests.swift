@testable import Douzhang
import XCTest

/// 測試用的一串番茄：一顆接一顆往下排，順便記出門。
struct TripTrail {
    static let day = Sample.key(3)
    /// 每一筆隔十分鐘，全部排在 11 月 3 日
    static let begin = Moment.local(2026, 11, 3, 9)

    var state = Store.blank()
    var sheet = TripSheet()
    var plots: [Int: TribePlot] = [:]
    var chosen: TripFind?
    var now = Moment.local(2026, 11, 3, 23)
    private(set) var time = TripTrail.begin
    private var count = 0

    var shot: TripSnapshot {
        Trip.snapshot(state, sheet: sheet, plots: plots, chosen: chosen, now: now)
    }

    var end: TripEnd? {
        shot.last?.end
    }

    /// 收下一顆。find 不給就是沒有記出門。
    mutating func keep(_ minutes: Double, flow: Double = 0, to find: TripFind? = nil) {
        let id = step(find)
        var bean = SyncSample.bean(id, at: time)
        bean.len = minutes
        bean.flow = flow
        state.days[TripTrail.day, default: DayRecord()].beans.append(bean)
    }

    /// 作廢一顆。
    mutating func void(_ minute: Int, to find: TripFind) {
        let id = step(find)
        var entry = SyncSample.voided(id, at: time)
        entry.minute = minute
        state.days[TripTrail.day, default: DayRecord()].voids.append(entry)
    }

    /// 兩樣工具都有：第 1 題選石刀，第 2 題選老人（人數不變）。
    mutating func learnTools(at time: Millis = TripTrail.begin) {
        sheet.answers = [1: TripAnswer(pick: 0, at: time), 2: TripAnswer(pick: 1, at: time)]
    }

    /// 地上放這麼多個小東西。
    mutating func build(smalls: Int) {
        plots = [:]
        for index in 0 ..< smalls {
            plots[index] = TribeSample.plot("t1", tier: 0)
        }
    }

    private mutating func step(_ find: TripFind?) -> String {
        count += 1
        time = TripTrail.begin + Double(count) * 10 * Moment.minute
        let id = "r\(1000 + count)"
        sheet.orders[id] = find?.id
        return id
    }
}

/// 一趟怎麼走：路程、紮營、帶回來、作廢、走熟了。
final class TripWalkTests: XCTestCase {
    private let river = TripFind(place: .river, tool: .bare, depth: 1)
    private let forest = TripFind(place: .forest, tool: .bare, depth: 1)
    private let mountain = TripFind(place: .mountain, tool: .bare, depth: 1)

    func test路程與深處要幾個人() {
        let near = TripPlace.allCases.map { TripFind(place: $0, tool: .jar, depth: 1) }
        let deep = TripPlace.allCases.map { TripFind(place: $0, tool: .jar, depth: 2) }
        XCTAssertEqual(near.map { TripRule.minutes($0) }, [15, 25, 50])
        XCTAssertEqual(deep.map { TripRule.minutes($0) }, [30, 50, 100])
        XCTAssertEqual(near.map { TripRule.people(for: $0) }, [1, 1, 1])
        XCTAssertEqual(deep.map { TripRule.people(for: $0) }, [2, 3, 4])
    }

    func test森林二十五分發現山上要兩顆五十分一顆就到() {
        var trail = TripTrail()
        trail.keep(25, to: forest)
        XCTAssertEqual(trail.end, .found(forest))
        XCTAssertEqual(trail.shot.found, [forest: trail.time])
        trail.keep(25, to: mountain)
        XCTAssertEqual(trail.end, .camped(mountain, left: 25, times: 1))
        XCTAssertEqual(trail.shot.walked, [mountain: 25])
        XCTAssertNil(trail.shot.found[mountain])
        trail.keep(25, to: mountain)
        XCTAssertEqual(trail.end, .found(mountain))
        XCTAssertTrue(trail.shot.walked.isEmpty)
        var long = TripTrail()
        long.keep(50, to: mountain)
        XCTAssertEqual(long.end, .found(mountain))
    }

    func test走到一半換地方再回來路程還在() {
        var trail = TripTrail()
        trail.keep(25, to: mountain)
        trail.keep(15, to: river)
        XCTAssertEqual(trail.end, .found(river))
        XCTAssertEqual(trail.shot.walked, [mountain: 25])
        trail.keep(20, to: mountain)
        XCTAssertEqual(trail.end, .camped(mountain, left: 5, times: 2))
        trail.keep(5, to: mountain)
        XCTAssertEqual(trail.end, .found(mountain))
    }

    func test作廢加路程不觸發發現也沒有物資() {
        var trail = TripTrail()
        trail.void(20, to: forest)
        XCTAssertEqual(trail.shot.walked, [forest: 20])
        XCTAssertNil(trail.shot.last)
        XCTAssertNil(trail.shot.ask)
        XCTAssertEqual(TribeRule.whole(Tribe.powerByType(trail.state)["t1"] ?? 0), 0)
        trail.keep(5, to: forest)
        XCTAssertEqual(trail.end, .found(forest))
    }

    func test作廢走過頭下一顆不管多短都發現() {
        var trail = TripTrail()
        trail.void(40, to: forest)
        XCTAssertTrue(trail.shot.found.isEmpty)
        XCTAssertEqual(TripPlan.left(forest, trail.shot), 0)
        trail.keep(1, to: forest)
        XCTAssertEqual(trail.end, .found(forest))
    }

    /// 不到五分鐘停掉的沒有任何紀錄，只剩一筆對不到的出門。
    func test對不到番茄的出門紀錄不算() {
        var trail = TripTrail()
        trail.sheet.orders["r9"] = forest.id
        XCTAssertTrue(trail.shot.found.isEmpty)
        XCTAssertTrue(trail.shot.walked.isEmpty)
        XCTAssertNil(trail.shot.last)
        XCTAssertNil(trail.shot.ask)
        XCTAssertEqual(trail.shot.tools, [.bare])
    }

    func test延長的分鐘有算一顆很長也只有一個發現() {
        var trail = TripTrail()
        trail.keep(15, flow: 10, to: forest)
        XCTAssertEqual(trail.end, .found(forest))
        trail.keep(90, to: river)
        XCTAssertEqual(trail.shot.found.count, 2)
        XCTAssertTrue(trail.shot.walked.isEmpty)
    }

    func test壞掉的分鐘當沒走不當掉() {
        var trail = TripTrail()
        trail.keep(.nan, to: forest)
        XCTAssertEqual(trail.end, .camped(forest, left: 25, times: 1))
        trail.keep(-9, to: forest)
        XCTAssertTrue(trail.shot.walked.isEmpty)
        trail.keep(1e300, to: forest)
        XCTAssertEqual(trail.end, .found(forest))
    }

    func test兩台同時帶回同一樣後面那顆是走熟了() {
        var trail = TripTrail()
        trail.keep(25, to: forest)
        let first = trail.time
        trail.keep(25, to: forest)
        XCTAssertEqual(trail.end, .familiar(.forest, times: 1))
        XCTAssertEqual(trail.shot.found, [forest: first])
        trail.keep(25, to: forest)
        XCTAssertEqual(trail.end, .familiar(.forest, times: 2))
    }

    func test沒有出門紀錄或編號不認得的那顆是空的() {
        var trail = TripTrail()
        trail.keep(25)
        XCTAssertEqual(trail.shot.last?.time, trail.time)
        XCTAssertEqual(trail.shot.last?.key, "r1001")
        XCTAssertNil(trail.end)
        XCTAssertTrue(trail.shot.found.isEmpty)
        // 部落關著的那顆：計畫照樣有，只是那顆沒有見聞
        XCTAssertEqual(trail.shot.plan, river)
        XCTAssertNil(trail.shot.ask)
        trail.sheet.orders["r1001"] = "sea-bare-1"
        XCTAssertNil(trail.end)
    }

    func test刪掉一顆它帶回來的跟著不見擺出來的也不畫() {
        var trail = TripTrail()
        trail.keep(25, to: forest)
        trail.keep(15, to: river)
        trail.sheet.answers = [4: TripAnswer(pick: 1, at: trail.time)]
        let shelf = [forest.id, "keep-drum", river.id, "keep-bone", "沒有這個"]
        XCTAssertEqual(
            Trip.shown(shelf, in: trail.shot),
            [.find(forest), .keep(.drum), .find(river)]
        )
        trail.state.days[TripTrail.day]?.beans.removeFirst()
        XCTAssertEqual(trail.shot.found.keys.map(\.id), [river.id])
        XCTAssertEqual(Trip.shown(shelf, in: trail.shot), [.keep(.drum), .find(river)])
    }

    func test先後照時刻不照放在哪一天() {
        var trail = TripTrail()
        trail.keep(25, to: mountain)
        trail.keep(25, to: mountain)
        // 後收的那顆放到前一天那一格（換時區才會有）
        let late = trail.state.days[TripTrail.day]?.beans.removeLast()
        trail.state.days[Sample.key(2)] = DayRecord(beans: [late].compactMap { $0 })
        XCTAssertEqual(trail.shot.found, [mountain: trail.time])
        XCTAssertEqual(trail.end, .found(mountain))
    }
}
