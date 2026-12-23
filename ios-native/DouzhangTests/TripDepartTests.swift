@testable import Douzhang
import XCTest

/// 出發那一刻怎麼排：往哪走、抽不抽得到、本事從下一趟才算、走到底拿不拿得齊。
final class TripDepartTests: XCTestCase {
    private func spot(_ x: Int, _ y: Int) -> LandSpot {
        LandSpot(x: x, y: y)
    }

    private func isOneWalk(_ order: TripOrder, from open: Set<LandSpot>) -> Bool {
        var seen = open.union([.home])
        for spot in order.legs.joined() {
            guard !seen.contains(spot), spot.around.contains(where: { seen.contains($0) }) else {
                return false
            }
            seen.insert(spot)
        }
        return true
    }

    // MARK: 往哪走

    func test目標走到了就改成自己挑() throws {
        var trail = TripTrail()
        trail.target = spot(3, -1)
        XCTAssertEqual(trail.shot.target, spot(3, -1))
        XCTAssertEqual(trail.shot.next, spot(0, -1))
        XCTAssertEqual(trail.shot.far, 4)
        var dice = TripDice(seed: 1)
        let order = try XCTUnwrap(trail.plan(&dice))
        XCTAssertEqual(order.legs.count, LandRule.legsMax)
        XCTAssertEqual(order.legs[3], [spot(3, -1)])
        XCTAssertFalse(order.wheel)
        XCTAssertTrue(isOneWalk(order, from: []))
        trail.keep(100, order: order)
        XCTAssertNil(trail.shot.target)
        XCTAssertNil(trail.shot.next)
        XCTAssertNil(trail.shot.far)
    }

    func test家開過的不在地圖上的不能當目標() {
        var trail = TripTrail()
        trail.keep(25, "0,-1||")
        for odd in [LandSpot.home, spot(0, -1), spot(6, 0)] {
            trail.target = odd
            XCTAssertNil(trail.shot.target)
            var dice = TripDice(seed: 2)
            XCTAssertNotNil(trail.plan(&dice))
        }
    }

    /// 沒選方向：第一格往看得到的動靜走。家旁邊的旅人離得最近。
    func test沒選就往最近的動靜() {
        for seed in UInt64(1) ... 20 {
            var dice = TripDice(seed: seed)
            XCTAssertEqual(TripTrail().plan(&dice)?.legs.first, [spot(0, 1)])
        }
    }

    func test同一個種子排出一樣的() {
        func line(_ seed: UInt64) -> [TripOrder?] {
            var dice = TripDice(seed: seed)
            return (0 ..< 10).map { _ in TripTrail().plan(&dice) }
        }
        XCTAssertEqual(line(3), line(3))
        XCTAssertNotEqual(line(3), line(4))
    }

    // MARK: 本事

    func test石輪從下一趟才生效() {
        var trail = TripTrail()
        var dice = TripDice(seed: 1)
        // 圓石頭在 (-1,-2)
        trail.keep(75, "-1,0;-1,-1;-1,-2||")
        trail.sheet.answers = [1: TripAnswer(pick: 0, time: trail.time)]
        XCTAssertEqual(trail.plan(&dice)?.wheel, false)
        let before = trail.stops
        trail.sheet.mixes = ["wheel": trail.time]
        XCTAssertEqual(trail.plan(&dice)?.wheel, true)
        // 已經走完的那趟不會多一格
        XCTAssertEqual(trail.stops, before)
    }

    func test小船順水每趟一次() throws {
        var trail = TripTrail()
        trail.keep(50, "1,0;2,0||")
        trail.sheet.answers = [1: TripAnswer(pick: 0, time: trail.time)]
        trail.target = spot(3, 0)
        for seed in UInt64(1) ... 20 {
            var dice = TripDice(seed: seed)
            trail.sheet.mixes = [:]
            let dry = try XCTUnwrap(trail.plan(&dice))
            XCTAssertTrue(dry.legs.allSatisfy { $0.count == 1 })
            trail.sheet.mixes = ["boat": trail.time]
            let order = try XCTUnwrap(trail.plan(&dice))
            XCTAssertEqual(order.legs.map(\.count), [2, 1, 1, 1, 1, 1, 1])
            XCTAssertEqual(order.legs[0][0], spot(3, 0))
            XCTAssertEqual(trail.shot.map.tiles[order.legs[0][1]]?.bio, .river)
            XCTAssertTrue(isOneWalk(order, from: Set(trail.shot.open.keys)))
        }
    }

    // MARK: 抽籤

    func test第一趟點哪一格都有發現而且湊得成() throws {
        for seed in UInt32(1) ... 40 {
            var dice = TripDice(seed: UInt64(seed))
            var trail = TripTrail()
            trail.draft = seed
            trail.target = dice.pick(LandSpots.all)
            let order = try XCTUnwrap(trail.plan(&dice))
            XCTAssertTrue(order.gift.map { TripRule.starters.contains($0) } ?? false)
            trail.keep(dice.pick([25, 50, 100]), order: order)
            XCTAssertFalse(trail.shot.found.isEmpty, "\(seed)")
            XCTAssertNotNil(MixRule.hint(trail.shot), "\(seed)")
        }
    }

    func test連兩趟沒發現下一趟一定有平常一成() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|river-1|")
        var dice = TripDice(seed: 5)
        let lucky = (0 ..< 1000).filter { _ in trail.plan(&dice)?.gift != nil }.count
        XCTAssertEqual(Double(lucky), 100, accuracy: 40)
        trail.keep(25, "1,-1||")
        trail.keep(25, "2,-1||")
        for _ in 0 ..< 30 {
            XCTAssertNotNil(trail.plan(&dice)?.gift)
        }
    }
}

/// 走到底拿不拿得齊。
final class TripFullTests: XCTestCase {
    /// 地圖走完時 24 樣都在，隨機的還沒抽完以前不會連三趟沒發現。
    /// 一千局以上在寫的時候用另一份程式跑過，這裡留幾十局。
    func test地圖走完時東西一定到齊() {
        for seed in UInt32(1) ... 24 {
            let minutes = [25.0, 50, 75, 100][Int(seed) % 4]
            var trail = TripTrail()
            trail.draft = seed
            var dice = TripDice(seed: UInt64(seed))
            var dry = 0
            var shot = trail.shot
            while !trail.shot.isDone, let order = trail.plan(&dice) {
                let before = shot.found.count
                let isLoose = TripRule.loose.contains { shot.found[$0] == nil }
                trail.keep(minutes, order: order)
                shot = trail.shot
                dry = shot.found.count > before ? 0 : dry + 1
                XCTAssertTrue(!isLoose || dry <= TripRule.dryMax, "\(seed)")
                if let recipe = MixRule.hint(shot) {
                    trail.sheet.mixes[recipe.made.rawValue] = trail.time
                }
                if shot.trips == 2 {
                    trail.sheet.answers[1] = TripAnswer(pick: 0, time: trail.time)
                }
                if shot.edge.isEmpty {
                    XCTAssertEqual(shot.found.count, 24, "\(seed)")
                }
            }
            XCTAssertTrue(trail.shot.isDone, "\(seed)")
            XCTAssertEqual(trail.shot.open.count, 120, "\(seed)")
        }
    }

    /// 兩台各走各的：格子都開了、東西還沒齊，就回走過的地方帶。
    func test格子開完還有沒帶回來的照樣出門() throws {
        var trail = TripTrail()
        for spot in LandSpots.all {
            trail.keep(25, "\(spot.text)||")
        }
        XCTAssertTrue(trail.shot.edge.isEmpty)
        XCTAssertFalse(trail.shot.isDone)
        var dice = TripDice(seed: 1)
        for count in 1 ... TripRule.loose.count {
            let order = try XCTUnwrap(trail.plan(&dice))
            trail.keep(25, order: order)
            XCTAssertEqual(trail.shot.found.count, 10 + count)
        }
        XCTAssertTrue(trail.shot.isDone)
        // 走完之後照樣出門，只是沒有格子要走
        XCTAssertEqual(trail.plan(&dice), TripOrder(legs: []))
        // 沒有記出門的（部落關著時收下）也一樣，剩的題目照樣會問
        trail.sheet.answers = [1: TripAnswer(pick: 0, time: trail.time + 1)]
        trail.keep(25)
        trail.now = trail.time + 48 * 60 * Moment.minute
        XCTAssertNil(trail.end)
        XCTAssertEqual(trail.shot.ask, 2)
    }
}

/// 第一區家以外的每一格。
enum LandSpots {
    static let all: [LandSpot] = {
        let range = -LandRule.reach ... LandRule.reach
        let spots = range.flatMap { south in range.map { LandSpot(x: $0, y: south) } }
        return spots.filter { $0 != .home }
    }()
}
