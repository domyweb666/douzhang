@testable import Douzhang
import XCTest

/// 收下之後怎麼走：開幾格、分鐘留著、帶回什麼、刪掉一趟。地圖是 7 號種子，見 TripTrail。
final class LandWalkTests: XCTestCase {
    private let traveler = LandMaker.traveler
    private let prow = TripFind(place: .river, number: 6)
    private let berry = TripFind(place: .river, number: 1)
    private let honey = TripFind(place: .forest, number: 4)

    private func spot(_ x: Int, _ y: Int) -> LandSpot {
        LandSpot(x: x, y: y)
    }

    // MARK: 開幾格

    func test照實際分鐘開前面幾步延長的也算() {
        var trail = TripTrail()
        trail.keep(25, "0,-1;1,-1;2,-1||")
        XCTAssertEqual(trail.stops.map(\.spot), [spot(0, -1)])
        XCTAssertEqual(trail.shot.stand, spot(0, -1))
        var long = TripTrail()
        long.keep(25, flow: 25, "0,-1;1,-1;2,-1||")
        XCTAssertEqual(long.stops.map(\.spot), [spot(0, -1), spot(1, -1)])
        XCTAssertEqual(long.shot.trips, 1)
        XCTAssertEqual(Set(long.stops.map(\.trip)), [1])
    }

    func test作廢與紮營的分鐘留到下一趟只用一次() {
        var trail = TripTrail()
        trail.void(8, "0,-1||")
        XCTAssertNil(trail.shot.last)
        XCTAssertTrue(trail.shot.open.isEmpty)
        trail.keep(5, "0,-1;1,-1||")
        XCTAssertEqual(trail.stops.map(\.spot), [spot(0, -1)])
        trail.keep(5, "1,-1||")
        XCTAssertEqual(trail.end, .camped(minutes: 5))
        XCTAssertEqual(trail.shot.trips, 1)
        trail.keep(4, "1,-1||")
        XCTAssertEqual(trail.end, .camped(minutes: 9))
        trail.keep(25, "1,-1;2,-1||")
        XCTAssertEqual(trail.stops.count, 1)
        trail.keep(5, "2,-1||")
        XCTAssertEqual(trail.end, .camped(minutes: 5))
    }

    func test壞掉的分鐘當沒走不當掉() {
        var trail = TripTrail()
        trail.keep(.nan, "0,-1||")
        trail.keep(-9, "0,-1||")
        XCTAssertEqual(trail.end, .camped(minutes: 0))
        trail.keep(1e300, "0,-1;1,-1;2,-1;3,-1;4,-1||")
        XCTAssertEqual(trail.stops.count, 4)
    }

    func test石輪兩格以上才多一格順水那步是兩格() {
        var short = TripTrail()
        short.keep(25, "0,-1;1,-1;2,-1||w")
        XCTAssertEqual(short.stops.count, 1)
        var long = TripTrail()
        long.keep(50, "0,-1;1,-1;2,-1;2,-2||w")
        XCTAssertEqual(long.stops.count, 3)
        var most = TripTrail()
        most.keep(180, "0,-1;1,-1;2,-1;3,-1;4,-1||w")
        XCTAssertEqual(most.stops.count, 5)
        var boat = TripTrail()
        boat.keep(25, "1,0+1,-1;2,-1||")
        XCTAssertEqual(boat.stops.map(\.spot), [spot(1, 0), spot(1, -1)])
    }

    func test還沒做的地區與家略過不當掉() {
        var trail = TripTrail()
        trail.keep(75, "0,0;6,0;0,-1||")
        XCTAssertEqual(trail.stops.map(\.spot), [spot(0, -1)])
        XCTAssertFalse(trail.shot.edge.contains(.home))
        XCTAssertEqual(trail.shot.edge.count, 6)
    }

    // MARK: 帶回什麼

    func test有固定的發現就不給抽到的之後還抽得到() {
        var trail = TripTrail()
        trail.keep(25, "0,1|\(honey.id)|")
        XCTAssertEqual(trail.shot.found, [traveler: trail.time])
        XCTAssertEqual(trail.stops.map(\.find), [traveler])
        trail.keep(25, "0,-1|\(honey.id)|")
        XCTAssertEqual(trail.shot.found[honey], trail.time)
        // 抽到的跟著那一格
        XCTAssertEqual(trail.shot.open[spot(0, -1)]?.find, honey)
    }

    /// 船頭跟營火湊不起來：第一趟抽到的照給，放在沒東西的那格。第二趟就不給。
    func test第一趟湊不成就照送() {
        let order = "1,0;2,0|\(berry.id)|"
        var trail = TripTrail()
        trail.keep(50, order)
        XCTAssertEqual(trail.stops.map(\.find), [berry, prow])
        XCTAssertNotNil(MixRule.hint(trail.shot))
        var later = TripTrail()
        later.keep(25, "-1,0||")
        later.keep(50, order)
        XCTAssertEqual(later.stops.map(\.find), [nil, prow])
        // 第一趟就遇到旅人：湊得成，不用照送
        var ready = TripTrail()
        ready.keep(50, "0,1;0,2|\(berry.id)|")
        XCTAssertEqual(ready.shot.found.count, 1)
    }

    /// (2,-3) 是平地：旁邊有別的格子就放別的格子，只有平地才放平地。
    func test抽到的先不放平地() {
        var trail = TripTrail()
        trail.keep(50, "2,-3;2,-2|\(berry.id)|")
        XCTAssertEqual(trail.stops.map(\.isBase), [true, false])
        XCTAssertEqual(trail.stops.map(\.find), [nil, berry])
        var only = TripTrail()
        only.keep(25, "2,-3|\(berry.id)|")
        XCTAssertEqual(only.stops.map(\.find), [berry])
    }

    /// 兩台走到同一格：晚的那趟沒有新格子，抽到的還是帶得回來，放在走過的那格。
    func test走的都是走過的格子() {
        var trail = TripTrail()
        trail.keep(25, "0,-1||")
        let first = trail.shot.open
        trail.keep(25, "0,-1||")
        XCTAssertEqual(trail.end, .walked([]))
        trail.keep(25, "0,-1|\(berry.id)|")
        XCTAssertEqual(trail.stops.map(\.spot), [spot(0, -1)])
        XCTAssertEqual(trail.shot.found, [berry: trail.time])
        XCTAssertEqual(trail.shot.open, first)
        trail.keep(25, "0,-1|\(berry.id)|")
        XCTAssertEqual(trail.end, .walked([]))
    }

    func test先後照時刻不照放在哪一天() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|\(berry.id)|")
        let first = trail.time
        trail.keep(25, "1,-1|\(berry.id)|")
        // 先收的那顆放到後一天那一格（換時區才會有）
        let early = trail.state.days[TripTrail.day]?.beans.removeFirst()
        trail.state.days[Sample.key(4)] = DayRecord(beans: [early].compactMap { $0 })
        XCTAssertEqual(trail.shot.found, [berry: first])
        XCTAssertEqual(trail.shot.last?.key, "r1002")
    }

    func test刪掉一趟格子蓋回霧材料不見湊的藏起來復原就回來() {
        var trail = TripTrail()
        trail.keep(25, "0,1||")
        trail.keep(25, "0,2||")
        trail.sheet.mixes = ["guest": trail.time]
        let before = trail.shot
        XCTAssertEqual(Array(before.made.keys), [.guest])
        let beans = trail.state.days[TripTrail.day]?.beans ?? []
        trail.state.days[TripTrail.day]?.beans.removeFirst()
        XCTAssertEqual(Array(trail.shot.open.keys), [spot(0, 2)])
        XCTAssertEqual(trail.shot.items, [.fire])
        XCTAssertTrue(trail.shot.made.isEmpty)
        // 孤零零的那格旁邊照樣走得過去
        XCTAssertTrue(trail.shot.edge.contains(spot(0, 1)))
        XCTAssertTrue(trail.shot.edge.contains(spot(0, 3)))
        trail.state.days[TripTrail.day]?.beans = beans
        XCTAssertEqual(trail.shot.open, before.open)
        XCTAssertEqual(trail.shot.made, before.made)
    }
}

/// 腳印指哪裡、霧裡看得到什麼。地圖是 7 號種子。
final class LandSignTests: XCTestCase {
    private func spot(_ x: Int, _ y: Int) -> LandSpot {
        LandSpot(x: x, y: y)
    }

    func test腳印指最近的固定發現() {
        var trail = TripTrail()
        trail.keep(25, "1,0||")
        XCTAssertEqual(trail.stops.first?.way, LandWay(east: 1, south: 0, near: true))
        trail.keep(25, "2,0||")
        XCTAssertNil(trail.stops.first?.way)
    }

    func test動靜兩格內看得到帳篷多一格() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.signs, [spot(0, 1): .smoke, spot(2, 0): .shadow])
        // (-1,-2) 在三格外；魚燈讓它看得到
        trail.sheet.answers = [1: TripAnswer(pick: 1, time: trail.now)]
        trail.keep(25, "3,-1||")
        trail.sheet.mixes = ["lantern": trail.time]
        XCTAssertEqual(trail.shot.signs[spot(-1, -2)], .shadow)
        var tent = TripTrail()
        tent.keep(25, "2,-3||")
        // (1,-2) 離帳篷兩格、(-1,-2) 離家三格離帳篷四格
        XCTAssertEqual(tent.shot.signs[spot(1, -2)], .smoke)
        XCTAssertNil(tent.shot.signs[spot(-1, -2)])
        // (3,-1) 離帳篷三格，離家四格
        XCTAssertEqual(tent.shot.signs[spot(3, -1)], .glow)
    }

    func test線索讓整種地形的固定發現都有動靜() {
        var trail = TripTrail()
        trail.sheet.answers = [3: TripAnswer(pick: 1, time: trail.now)]
        let seen = trail.shot.signs.keys.filter { trail.shot.map.tiles[$0]?.bio == .river }
        XCTAssertEqual(Set(seen), [spot(3, -1), spot(2, 0), spot(5, 0)])
    }
}
