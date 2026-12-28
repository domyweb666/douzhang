@testable import Douzhang
import XCTest

/// 暫時：不走地圖的新算法跟整份走一遍的舊算法一樣
final class TripHaulSameTests: XCTestCase {
    func test新舊算法一樣() {
        var dice = TripDice(seed: 28)
        var filled = 0
        for _ in 0 ..< 40 {
            var trail = TripTrail()
            for _ in 0 ..< 60 {
                let minutes = dice.pick([0, 0.5, 4, 5, 9.9, 10, 25, 25, 50, 90, -3, .nan])
                switch dice.pick([0, 1, 2, 3, 4, 5]) {
                case 0:
                    trail.void(dice.pick([0, 3, 8, 25]), "0,-1|||5|")
                case 1:
                    trail.keep(minutes)
                default:
                    var order = trail.plan(&dice)
                    order?.haul = dice.pick([0, 5, 15, 500])
                    trail.keep(minutes, order: order)
                }
                let old = Trip.hauled(trail.state, sheet: trail.sheet, plots: trail.plots)
                XCTAssertEqual(TripHaul.byType(trail.state, sheet: trail.sheet), old)
                filled += old.isEmpty ? 0 : 1
            }
        }
        XCTAssertGreaterThan(filled, 1000)
    }
}
