@testable import Douzhang
import XCTest

/// 按開始那一段每一塊第幾秒是什麼樣子：頭尾對得上、不跳。
final class PixelSunupTests: XCTestCase {
    private typealias Art = Tokens.Sunup

    func test待機的字淡到沒有計時中的字一開始就點得到() {
        for part in [PixelSunup.Part.words, .stock, .deck] {
            XCTAssertEqual(PixelSunup.look(part, at: 0).opacity, 1)
            XCTAssertEqual(PixelSunup.look(part, at: PixelSunup.ends(part)).opacity, 0)
        }
        XCTAssertEqual(PixelSunup.look(.run, at: 0).opacity, Tokens.Turn.faintest)
        XCTAssertEqual(PixelSunup.look(.run, at: PixelSunup.ends(.run)), PixelTurn.Look())
        for part in PixelSunup.Part.allCases {
            let last = PixelSunup.look(part, at: PixelSunup.ends(part))
            XCTAssertLessThan(PixelSunup.ends(part), Art.over)
            XCTAssertEqual(PixelSunup.look(part, at: .infinity), last, "\(part)")
        }
    }

    func test物資條一次往上收一階收滿十二點() {
        var before = 0.0
        for past in KneelSample.ticks(to: 0.3, from: 0) {
            let drop = PixelSunup.look(.stock, at: past).drop
            XCTAssertLessThanOrEqual(drop, before)
            XCTAssertEqual((drop / Art.stockStep).rounded() * Art.stockStep, drop)
            before = drop
        }
        XCTAssertEqual(before, -Art.stockRise)
    }

    func test太陽先整顆沉下去才從左邊升起來() {
        XCTAssertEqual(PixelSunup.sunk(0), 0)
        XCTAssertEqual(PixelSunup.sunk(Art.fallWait + Art.fallTime), 1)
        XCTAssertLessThan(Art.fallWait + Art.fallTime, Art.riseWait)
        XCTAssertEqual(PixelSunup.rise(Art.riseWait), 0)
        // 越沉越快
        let early = PixelSunup.sunk(0.2) - PixelSunup.sunk(0.1)
        let late = PixelSunup.sunk(0.5) - PixelSunup.sunk(0.4)
        XCTAssertGreaterThan(late, early)
    }

    func test太陽升過頭一點再落回剛好停在弧線起點() {
        var most = 0.0
        var before = 0.0
        for past in KneelSample.ticks(to: Art.over, from: Art.riseWait) {
            let share = PixelSunup.rise(past)
            // 1/60 秒一格，一格最多走八分之一：看得出是在升，不是跳
            XCTAssertLessThan(abs(share - before), 0.125, "\(past)")
            most = max(most, share)
            before = share
        }
        XCTAssertGreaterThan(most, 1.03)
        XCTAssertLessThanOrEqual(most, Art.riseOver)
        XCTAssertEqual(PixelSunup.rise(Art.riseWait + Art.riseTime), 1, accuracy: 0.0001)
        XCTAssertEqual(PixelSunup.rise(.infinity), 1, accuracy: 0.0001)
        XCTAssertEqual(PixelSunup.reach(900, 500, share: 1), 500)
        XCTAssertEqual(PixelSunup.reach(900, 500, share: 1.04), 484)
        XCTAssertEqual(PixelSunup.reach(900, 500, share: .nan), 500)
    }

    func test天色先變暮色再變清晨一階一階不回頭() {
        var dusks: Set<Double> = []
        var before = (dusk: 0.0, dawn: 0.0)
        for past in KneelSample.ticks(to: Art.over, from: 0) {
            let now = (dusk: PixelSunup.dusk(past), dawn: PixelSunup.dawn(past))
            XCTAssertGreaterThanOrEqual(now.dusk, before.dusk)
            XCTAssertGreaterThanOrEqual(now.dawn, before.dawn)
            if now.dawn > 0 {
                XCTAssertEqual(now.dusk, 1)
            }
            dusks.insert(now.dusk)
            before = now
        }
        XCTAssertLessThanOrEqual(dusks.count, Int(Art.duskSteps) + 1)
        XCTAssertEqual(before.dawn, 1)
    }

    func test弧線從左邊一顆顆冒出來同時最多兩顆是亮的() {
        for cells in [1, 25, 60] {
            var shown = 0
            for past in KneelSample.ticks(to: Art.over, from: 0) {
                let dots = (0 ..< cells).map { PixelSunup.dot($0, of: cells, at: past) }
                let seen = dots.prefix { $0 != .hidden }.count
                // 冒出來的一定連在左邊
                XCTAssertFalse(dots.dropFirst(seen).contains { $0 != .hidden })
                XCTAssertLessThanOrEqual(dots.filter { $0 == .hot }.count, 2)
                XCTAssertGreaterThanOrEqual(seen, shown)
                shown = seen
            }
            XCTAssertEqual(shown, cells)
            XCTAssertEqual(PixelSunup.dot(cells - 1, of: cells, at: Art.over), .plain)
        }
        XCTAssertEqual(PixelSunup.dot(0, of: 25, at: Art.arcWait), .hidden)
    }

    func test演完那一刻暖色與光芒都散了() {
        XCTAssertEqual(PixelSunup.bands(1).count, Art.bands)
        XCTAssertEqual(PixelSunup.rays(1.2).count, Art.rays)
        XCTAssertTrue(PixelSunup.rays(1).isEmpty)
        for past in [0, 0.5, Art.over + 0.001, 9, .infinity] {
            XCTAssertTrue(PixelSunup.bands(past).isEmpty, "\(past)")
            XCTAssertTrue(PixelSunup.rays(past).isEmpty, "\(past)")
        }
        XCTAssertEqual(PixelSunup.cloud(Art.over), 0)
        XCTAssertGreaterThanOrEqual(Art.over, Art.riseWait + Art.riseTime)
        XCTAssertGreaterThanOrEqual(Art.over, Art.dawnWait + Art.dawnTime)
    }
}
