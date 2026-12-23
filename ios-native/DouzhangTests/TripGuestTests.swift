@testable import Douzhang
import XCTest

/// 客人什麼時候來、東西放哪、亮著的格子怎麼拿。地圖是 7 號種子。
final class TripGuestTests: XCTestCase {
    private let east = LandSpot(x: 2, y: -1)
    private let north = LandSpot(x: 0, y: -1)

    private func order(_ trail: TripTrail, seed: UInt64 = 1) throws -> TripOrder {
        var dice = TripDice(seed: seed)
        return try XCTUnwrap(trail.plan(&dice))
    }

    private func numbers(_ trail: TripTrail) -> [Int] {
        trail.shot.guests.map(\.number)
    }

    /// 有澡堂、走過三趟，第一位客人到了。
    private func bathed(_ more: [CraftKind] = []) -> TripTrail {
        var trail = TripTrail()
        trail.raise([.bath] + more)
        trail.goEast()
        return trail
    }

    // MARK: 什麼時候來

    func test澡堂蓋好後第三趟到而且一直等() {
        var trail = TripTrail()
        trail.raise([.bath])
        trail.keep(25, "0,-1||")
        trail.keep(25, "1,-1||")
        XCTAssertEqual(numbers(trail), [])
        trail.keep(25, "2,-1||")
        XCTAssertEqual(numbers(trail), [0])
        XCTAssertEqual(trail.shot.last?.came, trail.shot.guests.first)
        for _ in 0 ..< 10 {
            trail.keep(25, "3,-1||")
            XCTAssertEqual(numbers(trail), [0])
            XCTAssertNil(trail.shot.last?.came)
        }
        // 拆了澡堂，別的條件也沒到：不來了
        trail.raise([])
        XCTAssertEqual(numbers(trail), [])
    }

    func test有高台早一趟() {
        var trail = TripTrail()
        trail.raise([.bath, .sun])
        trail.keep(25, "0,-1||")
        XCTAssertEqual(numbers(trail), [])
        trail.keep(25, "1,-1||")
        XCTAssertEqual(numbers(trail), [0])
    }

    func test霧散光後第三趟到() {
        var trail = TripTrail()
        trail.clearFog()
        for _ in 0 ..< 3 {
            XCTAssertEqual(numbers(trail), [])
            trail.keep(25, "||")
        }
        XCTAssertEqual(numbers(trail), [0])
        XCTAssertFalse(trail.shot.open.isEmpty)
    }

    func test二十四樣到齊後第三趟到() {
        var trail = TripTrail()
        let tiles = trail.shot.map.tiles
        var plain = LandSpots.all.filter { LandMaker.sign(tiles[$0]?.kind ?? .sight) == nil }
        var loose = TripRule.loose
        for spot in Set(LandSpots.all).subtracting(plain).sorted(by: { $0.isBefore($1) }) {
            trail.keep(25, "\(spot.text)||")
        }
        while trail.shot.found.count < TripFind.all.count, let gift = loose.popLast() {
            trail.keep(25, "\(plain.removeFirst().text)|\(gift.id)|")
        }
        XCTAssertEqual(trail.shot.found.count, TripFind.all.count)
        XCTAssertFalse(trail.shot.edge.isEmpty)
        for _ in 0 ..< 3 {
            XCTAssertEqual(numbers(trail), [])
            trail.keep(25, "\(plain.removeFirst().text)||")
        }
        XCTAssertEqual(numbers(trail), [0])
    }

    func test招待後再走三趟才來下一位有高台兩趟() {
        for (crafts, gap) in [([CraftKind](), 3), ([.sun], 2)] {
            var trail = bathed(crafts)
            trail.buy(.guest(0), spot: east, after: 1)
            for _ in 0 ..< gap {
                XCTAssertEqual(numbers(trail), [])
                trail.keep(25, "3,-1||")
            }
            XCTAssertEqual(numbers(trail), [1])
        }
    }

    func test大屋同時等兩位先招待哪一位都行() {
        var trail = bathed([.books])
        XCTAssertEqual(numbers(trail), [0, 1])
        trail.buy(.guest(1), spot: east, after: 1)
        XCTAssertEqual(numbers(trail), [0])
        for _ in 0 ..< 3 {
            trail.keep(25, "3,-1||")
        }
        XCTAssertEqual(numbers(trail), [0, 2])
    }

    func test十四位都來過就從頭再來每台一樣() {
        for seed in UInt32(1) ... 50 {
            let order = GuestRule.order(seed: seed)
            XCTAssertEqual(order.sorted(), Array(0 ..< GuestRule.count))
            XCTAssertEqual(order, GuestRule.order(seed: seed))
        }
        XCTAssertNotEqual(GuestRule.order(seed: 1), GuestRule.order(seed: 2))
        let order = GuestRule.order(seed: 7)
        let round = (0 ..< 28).map { GuestRule.guest($0, order: order) }
        XCTAssertEqual(round.map(\.who), order + order)
        XCTAssertEqual(round.map(\.isBack), (0 ..< 28).map { $0 >= 14 })
        // 四種地形都有人，每位剛好一種
        let lands = Dictionary(grouping: 0 ..< GuestRule.count) { GuestRule.bio($0) }
        XCTAssertEqual(lands.mapValues(\.count), [.meadow: 3, .river: 3, .forest: 4, .mountain: 4])
    }

    // MARK: 東西放哪

    func test東西放在走開過的空格先挑那種地形離家最遠() throws {
        var trail = TripTrail()
        trail.clearFog()
        for who in 0 ..< GuestRule.count {
            let guest = TripGuest(number: 0, who: who, isBack: false)
            let spot = try XCTUnwrap(TripShop.place(guest, trail.shot))
            let stop = try XCTUnwrap(trail.shot.open[spot])
            XCTAssertNil(stop.find)
            XCTAssertFalse(stop.isBase)
            XCTAssertEqual(stop.bio, GuestRule.bio(who))
            let rivals = trail.shot.open.values.filter { rival in
                rival.bio == stop.bio && rival.find == nil && !rival.isBase
            }
            XCTAssertEqual(rivals.map { $0.spot.gap(.home) }.max(), spot.gap(.home))
            // 那格已經有別的客人的東西：換一格
            var busy = trail
            busy.buy(.guest(0), spot: spot)
            XCTAssertNotEqual(TripShop.place(guest, busy.shot), spot)
        }
    }

    @MainActor
    func test沒有格子就不收() {
        var trail = TripTrail()
        trail.raise([.bath])
        for _ in 0 ..< 3 {
            trail.keep(25, "6,0||")
        }
        XCTAssertEqual(numbers(trail), [0])
        XCTAssertNil(TripShop.quote(.guest(0), trail.shot))
        let book = TripBook(folder: nil)
        let rich = TribeLand.stocks(TribeSample.have(["t1": 900]), plots: [:])
        let bought = book.buy(.guest(0), shot: trail.shot, stocks: rich, now: trail.time)
        XCTAssertNil(bought)
        XCTAssertTrue(book.sheet.buys.isEmpty)
    }

    // MARK: 去拿

    func test點了亮著的格子第一步就去拿不拿兩次() throws {
        var trail = bathed()
        let guest = try XCTUnwrap(trail.shot.guests.first)
        trail.buy(.guest(0), spot: north, after: 1)
        XCTAssertEqual(trail.shot.news, [north: guest])
        // 霧還在、沒點：照舊走霧
        XCTAssertFalse(try order(trail).legs.joined().contains(north))
        trail.target = north
        XCTAssertEqual(trail.shot.next, north)
        XCTAssertEqual(trail.shot.far, 1)
        let made = try order(trail)
        XCTAssertEqual(made.legs.first, [north])
        let people = trail.shot.people
        trail.keep(25, order: made)
        XCTAssertEqual(trail.stops.first?.guest, guest)
        XCTAssertEqual(trail.shot.goodies, [guest])
        XCTAssertEqual(trail.shot.people, people + 1)
        XCTAssertTrue(trail.shot.news.isEmpty)
        XCTAssertNil(trail.shot.target)
        // 另一台也排了同一格：不會再拿一次
        trail.keep(25, "0,-1||")
        XCTAssertEqual(trail.end, .walked([]))
        XCTAssertEqual(trail.shot.goodies, [guest])
    }

    func test霧散光自己去拿先招待的先去() throws {
        var trail = TripTrail()
        trail.clearFog()
        trail.buy(.guest(1), spot: east, after: 1)
        trail.buy(.guest(0), spot: north, after: 2)
        XCTAssertEqual(try order(trail).legs, [[east], [north]])
        trail.target = north
        XCTAssertEqual(try order(trail).legs, [[north], [east]])
        trail.target = nil
        let made = try order(trail)
        trail.keep(25, order: made)
        XCTAssertEqual(trail.shot.goodies.map(\.number), [1])
        // 只剩一格可走：乾糧留著
        trail.raise([.stall])
        trail.buy(.food(0))
        XCTAssertFalse(try order(trail).hasFood)
    }

    func test刪掉一顆前後還是一致() {
        var trail = bathed()
        trail.buy(.guest(0), spot: north, after: 1)
        trail.keep(25, "0,-1||")
        XCTAssertEqual(trail.shot.goodies.count, 1)
        let whole = trail
        // 去拿的那顆不見了：又亮起來
        trail.erase(4)
        XCTAssertTrue(trail.shot.goodies.isEmpty)
        XCTAssertEqual(Array(trail.shot.news.keys), [north])
        // 走開那格的那顆不見了：後來那趟變成走開它，東西還在那裡等
        trail = whole
        trail.erase(1)
        XCTAssertNotNil(trail.shot.open[north])
        XCTAssertTrue(trail.shot.goodies.isEmpty)
        XCTAssertEqual(Array(trail.shot.news.keys), [north])
        XCTAssertEqual(trail.shot.spent, whole.shot.spent)
        // 兩顆都不見了：蓋回霧就不亮
        trail.erase(4)
        XCTAssertTrue(trail.shot.news.isEmpty)
        XCTAssertEqual(trail.shot.hosted, 1)
    }
}

/// 兩台的時鐘不一樣時。
extension TripGuestTests {
    /// 另一台的時鐘比較快：招待的時刻還沒到，去了也拿不到，先照平常走。
    func test還沒到招待的時刻不排去那格() {
        var trail = bathed()
        trail.buy(.guest(0), spot: north, after: Moment.minute * 60)
        trail.target = north
        for (now, goes) in [(trail.time, false), (trail.time + Moment.minute * 60, true)] {
            var dice = TripDice(seed: 1)
            let order = Trip.depart(
                trail.state,
                sheet: trail.sheet,
                plots: trail.plots,
                draft: trail.draft,
                target: trail.target,
                now: now,
                using: &dice
            )
            XCTAssertFalse(order.legs.isEmpty)
            XCTAssertEqual(order.legs.joined().contains(north), goes)
        }
    }
}
