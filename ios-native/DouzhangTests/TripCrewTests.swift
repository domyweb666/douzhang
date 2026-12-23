@testable import Douzhang
import XCTest

/// 人多的好處：多一隊自己走開一格、多搬物資。搬回來的不會比那顆自己換到的多。
final class TripCrewTests: XCTestCase {
    private func order(_ trail: TripTrail, seed: UInt64 = 1) throws -> TripOrder {
        var dice = TripDice(seed: seed)
        return try XCTUnwrap(trail.plan(&dice))
    }

    func test幾個人每幾趟多一隊() {
        let every = [4: 0, 5: 3, 9: 3, 10: 2, 19: 2, 20: 1, 60: 1]
        for (people, gap) in every {
            for trip in 1 ... 12 {
                let has = gap > 0 && trip % gap == 0
                let made = CrewRule.hasTeam(people: people, trip: trip)
                XCTAssertEqual(made, has, "\(people) \(trip)")
            }
        }
        let hauls = [0: 0, 9: 0, 10: 5, 19: 5, 20: 10, 9999: 500]
        for (people, haul) in hauls {
            XCTAssertEqual(CrewRule.haul(people: people, crafts: []), haul)
        }
        XCTAssertEqual(CrewRule.haul(people: 10, crafts: [.cart]), 10)
    }

    func test隊伍從哪一趟開始不走排好的格子() throws {
        for (people, trip) in [(5, 3), (10, 2), (20, 1)] {
            for seed in UInt64(1) ... 15 {
                var trail = TripTrail()
                trail.settle(people: people)
                XCTAssertEqual(trail.shot.people, people)
                for _ in 1 ..< trip {
                    let early = try order(trail, seed: seed)
                    XCTAssertNil(early.team)
                    trail.keep(25, order: early)
                }
                let made = try order(trail, seed: seed)
                let team = try XCTUnwrap(made.team)
                XCTAssertFalse(made.legs.joined().contains(team))
                XCTAssertTrue(trail.shot.edge.contains(team))
                trail.keep(25, order: made)
                let last = try XCTUnwrap(trail.stops.last)
                XCTAssertEqual(last.spot, team)
                XCTAssertTrue(last.isTeam)
                XCTAssertEqual(last.isThird, people == 20)
                XCTAssertEqual(trail.stops.filter(\.isTeam).count, 1)
                // 村民自己停在哪不受影響
                XCTAssertEqual(trail.shot.stand, made.legs[0].last)
            }
        }
    }

    func test四個人永遠沒有隊伍() throws {
        var trail = TripTrail()
        trail.settle(people: 4)
        for seed in UInt64(1) ... 12 {
            let made = try order(trail, seed: seed)
            XCTAssertNil(made.team)
            trail.keep(25, order: made)
        }
    }

    func test隊伍從最後改建的據點旁邊走() throws {
        var trail = TripTrail()
        trail.settle(people: 20)
        trail.keep(25, "-4,0||")
        trail.buy(.camp(LandSpot(x: -4, y: 0), level: 1))
        let team = try XCTUnwrap(order(trail).team)
        XCTAssertEqual(team.gap(LandSpot(x: -4, y: 0)), 1)
    }

    // MARK: 搬回來

    func test搬的不超過那顆換到的進那顆的標籤() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|||5|")
        XCTAssertEqual(trail.shot.last?.haul, 5)
        trail.keep(10, "1,-1|||20|")
        XCTAssertEqual(trail.shot.last?.haul, 10)
        XCTAssertEqual(trail.shot.hauled, ["t1": 15])
        let stock = TribeLand.stocks(trail.state, plots: [:], trip: trail.shot).first
        XCTAssertEqual(stock?.balance, 25 + 10 + 15)
        // 刪掉那顆：搬回來的也跟著不見
        trail.erase(1)
        XCTAssertEqual(trail.shot.hauled, ["t1": 10])
    }

    func test超過每日上限的紮營的作廢的沒有() {
        var trail = TripTrail()
        trail.keep(5, "0,-1|||5|")
        XCTAssertEqual(trail.shot.last?.haul, 0)
        trail.void(8, "0,-1|||5|")
        XCTAssertTrue(trail.shot.hauled.isEmpty)
        trail.keep(600)
        trail.keep(25, "0,-1|||5|")
        XCTAssertEqual(trail.stops.count, 1)
        XCTAssertEqual(trail.shot.last?.haul, 0)
        XCTAssertTrue(trail.shot.hauled.isEmpty)
    }

    func test地圖走完照樣搬算走了一趟() {
        var trail = TripTrail()
        trail.keep(25, "|||5|")
        XCTAssertEqual(trail.end, .hauled)
        XCTAssertEqual(trail.shot.trips, 1)
        XCTAssertEqual(trail.shot.last?.haul, 5)
        XCTAssertTrue(trail.shot.open.isEmpty)
    }

    /// 部落關著時收下的沒有出門紀錄：不記、不給、不問，乾糧與客人都不動。
    func test部落關著收下的什麼都不算() {
        var trail = TripTrail()
        trail.raise([.stall, .bath, .cart])
        trail.goEast()
        trail.buy(.food(0))
        let before = trail.shot
        for _ in 0 ..< 5 {
            trail.keep(25)
        }
        let after = trail.shot
        XCTAssertNil(after.last?.end)
        XCTAssertNil(after.last?.came)
        XCTAssertEqual(after.last?.haul, 0)
        XCTAssertEqual(after.trips, before.trips)
        XCTAssertEqual(after.open, before.open)
        XCTAssertEqual(after.guests, before.guests)
        XCTAssertEqual(after.hauled, before.hauled)
        XCTAssertEqual(after.ask, before.ask)
        XCTAssertTrue(after.hasFood)
    }
}
