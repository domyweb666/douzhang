@testable import Douzhang
import XCTest

/// 建築、據點、人數讓出門變成怎樣：每種效果各一條，拆掉就沒了，正在走的那趟不變。地圖是 7 號種子。
final class TripCraftTests: XCTestCase {
    private func spot(_ x: Int, _ y: Int) -> LandSpot {
        LandSpot(x: x, y: y)
    }

    private func order(_ trail: TripTrail, seed: UInt64 = 1) throws -> TripOrder {
        var dice = TripDice(seed: seed)
        return try XCTUnwrap(trail.plan(&dice))
    }

    // MARK: 建築

    func test雞舍讓抽到的機會變多() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|river-1|")
        func lucky() -> Double {
            var dice = TripDice(seed: 5)
            return Double((0 ..< 1000).filter { _ in trail.plan(&dice)?.gift != nil }.count)
        }
        XCTAssertEqual(lucky(), 100, accuracy: 40)
        trail.raise([.coop])
        XCTAssertEqual(lucky(), 250, accuracy: 60)
        trail.raise([])
        XCTAssertEqual(lucky(), 100, accuracy: 40)
    }

    func test推車棚從下一趟才多搬() throws {
        var trail = TripTrail()
        let early = try order(trail)
        XCTAssertEqual(early.haul, 0)
        // 路上才蓋好的：這一趟不變
        trail.raise([.cart])
        trail.keep(25, order: early)
        XCTAssertEqual(trail.shot.last?.haul, 0)
        XCTAssertEqual(trail.shot.haul, 5)
        let later = try order(trail)
        XCTAssertEqual(later.haul, 5)
        // 出發之後拆掉的也不變
        trail.raise([])
        trail.keep(25, order: later)
        XCTAssertEqual(trail.shot.last?.haul, 5)
        XCTAssertEqual(try order(trail).haul, 0)
    }

    func test畫圖的屋子與草屋說得出配什麼() {
        var trail = TripTrail()
        XCTAssertTrue(trail.shot.matches.isEmpty)
        // 旅人配營火湊得成，船頭要石刀
        let known: [LandSpot: LandMatch] = [spot(0, 1): .with(.fire), spot(2, 0): LandMatch.none]
        trail.raise([.paint])
        XCTAssertEqual(trail.shot.matches, known)
        trail.raise([])
        XCTAssertTrue(trail.shot.matches.isEmpty)
        trail.buy(.camp(.home, level: 1))
        XCTAssertEqual(trail.shot.matches[spot(0, 1)], .with(.fire))
        XCTAssertEqual(trail.shot.matches[spot(2, 0)], LandMatch.none)
        // 說得出配什麼，但不說那是什麼：只有看得到動靜的才有
        XCTAssertTrue(Set(trail.shot.matches.keys).isSubset(of: trail.shot.signs.keys))
    }

    func test高台看得到整張地圖() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.signs.count, 2)
        trail.raise([.sun])
        let all = trail.shot.map.tiles.filter { LandMaker.sign($0.value.kind) != nil }
        XCTAssertEqual(Set(trail.shot.signs.keys), Set(all.keys))
        trail.raise([])
        XCTAssertEqual(trail.shot.signs.count, 2)
    }

    func test攤子才換得到乾糧下一趟帶著走() throws {
        var trail = TripTrail()
        XCTAssertNil(TripShop.quote(.food, trail.shot))
        XCTAssertFalse(try order(trail).hasFood)
        trail.raise([.stall])
        XCTAssertEqual(TripShop.quote(.food, trail.shot)?.cost, 50)
        trail.buy(.food(0))
        XCTAssertTrue(trail.shot.hasFood)
        XCTAssertTrue(try order(trail).hasFood)
    }

    func test建築帶人來拆掉就走() {
        var trail = TripTrail()
        for kind in CraftKind.allCases {
            trail.raise([kind])
            XCTAssertEqual(trail.shot.people, 1 + kind.folk, kind.rawValue)
        }
        trail.raise([])
        XCTAssertEqual(trail.shot.people, 1)
    }

    // MARK: 據點

    func test據點帶人動靜多看一格格子蓋回霧先藏起來() {
        var trail = TripTrail()
        trail.keep(25, "2,-3||")
        XCTAssertEqual(trail.shot.camps, [.home: 0, spot(2, -3): 0])
        XCTAssertNil(trail.shot.signs[spot(-1, -2)])
        trail.buy(.camp(.home, level: 1))
        // (-1,-2) 離家三格
        XCTAssertNotNil(trail.shot.signs[spot(-1, -2)])
        XCTAssertEqual(trail.shot.people, 2)
        trail.buy(.camp(spot(2, -3), level: 1))
        trail.buy(.camp(spot(2, -3), level: 2))
        XCTAssertEqual(trail.shot.camps, [.home: 1, spot(2, -3): 2])
        XCTAssertEqual(trail.shot.people, 5)
        let before = trail.shot
        let beans = trail.state.days[TripTrail.day]?.beans ?? []
        trail.erase(1)
        XCTAssertEqual(trail.shot.camps, [.home: 1])
        XCTAssertEqual(trail.shot.people, 2)
        // 花掉的不退
        XCTAssertEqual(trail.shot.spent, before.spent)
        trail.state.days[TripTrail.day]?.beans = beans
        XCTAssertEqual(trail.shot, before)
    }

    func test第一格離石頭屋三格內才多走一格() throws {
        var trail = TripTrail()
        trail.buy(.camp(.home, level: 1))
        XCTAssertFalse(try order(trail).isNear)
        trail.buy(.camp(.home, level: 2))
        XCTAssertTrue(try order(trail).isNear)
        for text in ["1,0||", "2,0||", "3,0||", "4,0||"] {
            trail.keep(25, text)
        }
        trail.target = spot(5, 0)
        XCTAssertFalse(try order(trail).isNear)
    }

    // MARK: 步數

    func test各種加成走幾格() {
        let legs = "0,-1;1,-1;2,-1;3,-1;4,-1;5,-1;5,-2"
        let steps = [25.0: 1, 44: 1, 45: 2, 50: 2, 75: 3, 100: 4, 180: 4]
        for (minutes, count) in steps {
            for bits in 0 ..< 8 {
                let (wheel, food, near) = (bits & 1 > 0, bits & 2 > 0, bits & 4 > 0)
                let marks = (wheel ? "w" : "") + (food ? "f" : "") + (near ? "s" : "")
                var trail = TripTrail()
                trail.keep(minutes, "\(legs)||\(marks)")
                let more = (wheel && count > 1 ? 1 : 0) + (food ? 1 : 0) + (near ? 1 : 0)
                XCTAssertEqual(trail.stops.count, count + more, "\(minutes) \(marks)")
            }
        }
    }

    func test乾糧沒有多走到就留著() {
        for (minutes, legs, isEaten) in [
            (50.0, "0,-1;1,-1", false),
            (25, "0,-1;1,-1", true),
            (50, "0,-1;1,-1;2,-1", true),
        ] {
            var trail = TripTrail()
            trail.raise([.stall])
            trail.buy(.food(0))
            trail.keep(minutes, "\(legs)||f")
            XCTAssertEqual(trail.shot.hasFood, !isEaten, "\(minutes) \(legs)")
            XCTAssertEqual(trail.shot.eaten, isEaten ? 1 : 0)
        }
    }

    func test紮營什麼加成都不給乾糧還在() {
        var trail = TripTrail()
        trail.raise([.stall])
        trail.buy(.food(0))
        trail.keep(9, "0,-1;1,-1;2,-1;3,-1||wfs|5|")
        XCTAssertEqual(trail.end, .camped(minutes: 9))
        XCTAssertTrue(trail.shot.hasFood)
        XCTAssertEqual(trail.shot.last?.haul, 0)
        trail.void(20, "0,-1;1,-1;2,-1;3,-1||wfs|5|")
        XCTAssertTrue(trail.shot.hasFood)
        XCTAssertTrue(trail.shot.hauled.isEmpty)
        // 9 + 20 + 5 分：走一格，乾糧與石頭屋各多一格
        trail.keep(5, "0,-1;1,-1;2,-1;3,-1||wfs|5|")
        XCTAssertEqual(trail.stops.count, 3)
        XCTAssertFalse(trail.shot.hasFood)
        XCTAssertEqual(trail.shot.eaten, 1)
    }
}
