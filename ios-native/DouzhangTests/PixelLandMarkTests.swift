@testable import Douzhang
import XCTest

/// 地圖上的記號：據點改到第幾級、亮著的格子、動靜旁邊的小「＋」。
final class PixelLandMarkTests: XCTestCase {
    private let river = LandSpot(x: 1, y: 0)
    private let smoky = LandSpot(x: 2, y: 0)
    private let window = LandWindow(top: LandSpot(x: -3, y: -3), columns: 7, rows: 7)

    /// 右邊那格走開了，再過去一格在冒煙
    private func makeShot() -> TripSnapshot {
        let tile = LandTile(bio: .meadow, kind: .sight, roll: 0)
        var home = tile
        home.kind = .home
        let tiles = [LandSpot.home: home, river: tile, smoky: tile]
        var shot = TripShotSample.blank(LandMap(seed: 7, tiles: tiles))
        shot.open = [
            river: LandStop(spot: river, bio: .meadow, trip: 1, time: 1, key: "r1", roll: 0),
        ]
        shot.signs = [smoky: .smoke]
        return shot
    }

    /// 會動的那張，那一格有沒有金色
    private func hasGold(_ scene: LandScene, _ spot: LandSpot) -> Bool {
        let painter = LandLivePainter(scene: scene, window: window, dark: false)
        let paper = painter.paper(frame: 0)
        let gold = LandInks.scene(dark: false)[.gold]
        let origin = window.origin(spot)
        let side = 0 ..< Tokens.Land.side
        return side.contains { x in
            side.contains { y in paper.tone(x: origin.x + x, y: origin.y + y) == gold }
        }
    }

    func test家照等級畫不同的屋子() {
        var shot = makeShot()
        for level in 0 ... 2 {
            shot.camps = [.home: level]
            guard case let .open(yard) = LandScene(shot).look(.home) else {
                return XCTFail("家應該開著")
            }
            XCTAssertEqual(yard.thing, .home(nil, level: level))
        }
    }

    func test走到的平地照等級畫() {
        var shot = makeShot()
        shot.open[river]?.isBase = true
        shot.camps = [.home: 0, river: 2]
        guard case let .open(yard) = LandScene(shot).look(river) else {
            return XCTFail("平地應該開著")
        }
        XCTAssertEqual(yard.thing, .base(level: 2))
    }

    func test亮著的與配得上的有自己的記號() {
        var shot = makeShot()
        XCTAssertFalse(hasGold(LandScene(shot), river))
        XCTAssertFalse(hasGold(LandScene(shot), smoky))
        shot.news = [river: TripGuest(number: 0, who: 0, isBack: false)]
        shot.matches = [smoky: .with(.fire)]
        XCTAssertTrue(hasGold(LandScene(shot), river))
        XCTAssertTrue(hasGold(LandScene(shot), smoky))
    }

    func test手上沒有配得上的不畫加號() {
        var shot = makeShot()
        shot.matches = [smoky: LandMatch.none]
        XCTAssertEqual(LandScene(shot).fits, [])
        XCTAssertFalse(hasGold(LandScene(shot), smoky))
    }
}
