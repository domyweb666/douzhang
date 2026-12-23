@testable import Douzhang
import XCTest

/// 迷霧地圖的畫法：哪格是地、哪格是霧，會動的跟不會動的分兩張，快取有上限。
final class PixelLandTests: XCTestCase {
    private typealias Land = Tokens.Land

    private let river = LandSpot(x: 1, y: 0)
    private let forest = LandSpot(x: 0, y: -1)
    private let smoky = LandSpot(x: 2, y: 0)
    private let stream = TripFind(place: .river, number: 2)

    /// 5×5 的小地圖：家的右邊是河、上面是森林，其他是草地
    private func makeScene() -> LandScene {
        var tiles: [LandSpot: LandTile] = [:]
        for x in -2 ... 2 {
            for y in -2 ... 2 {
                tiles[LandSpot(x: x, y: y)] = LandTile(bio: .meadow, kind: .sight, roll: 0)
            }
        }
        tiles[.home]?.kind = .home
        tiles[river] = LandTile(bio: .river, kind: .find(stream), roll: 0)
        tiles[forest] = LandTile(bio: .forest, kind: .track, roll: 0)
        tiles[smoky]?.kind = .base
        let shot = TripSnapshot(
            map: LandMap(seed: 7, tiles: tiles),
            open: [
                river: stop(river, .river, trip: 1, find: stream),
                forest: stop(forest, .forest, trip: 2, way: LandWay(east: 1, south: 0, near: true)),
            ],
            edge: [],
            signs: [smoky: .smoke],
            trips: 2,
            stand: forest,
            target: nil,
            next: nil,
            far: nil,
            isDone: false,
            found: [stream: 1],
            made: [:],
            items: [.fire, .find(stream)],
            fresh: [],
            people: 2,
            tales: [],
            ask: nil,
            last: nil
        )
        return LandScene(shot)
    }

    private func stop(
        _ spot: LandSpot,
        _ bio: LandBio,
        trip: Int,
        find: TripFind? = nil,
        way: LandWay? = nil
    ) -> LandStop {
        LandStop(
            spot: spot,
            bio: bio,
            trip: trip,
            time: Millis(trip),
            key: "r\(trip)",
            find: find,
            way: way,
            roll: 0
        )
    }

    private func makeWindow() -> LandWindow {
        LandWindow(top: LandSpot(x: -3, y: -3), columns: 7, rows: 7)
    }

    /// 那一格裡用到的顏色
    private func tones(_ paper: LandPaper, _ spot: LandSpot) -> Set<UInt32> {
        let origin = makeWindow().origin(spot)
        var found: Set<UInt32> = []
        for x in 0 ..< Land.side {
            for y in 0 ..< Land.side {
                found.insert(paper.tone(x: origin.x + x, y: origin.y + y) ?? 0)
            }
        }
        return found
    }

    func test每種顏色淺色深色都有() {
        for dye in LandDye.allCases {
            XCTAssertNotNil(Land.dyes[dye], "\(dye)")
        }
        XCTAssertEqual(LandInks.pixel(RGB(hex: 0x6D6079)), 0xFF6D_6079)
        XCTAssertEqual(LandInks.scene(dark: false)[.gold], 0xFFFF_D95A)
        XCTAssertNotEqual(LandInks.scene(dark: true)[.mist], LandInks.scene(dark: false)[.mist])
    }

    func test一格對到整數個螢幕像素() {
        for scale in [2.0, 3.0] {
            let exact = Double(Land.cell) * scale / Double(Land.side)
            XCTAssertEqual(exact, exact.rounded())
        }
    }

    func test亂數跟原型一樣() {
        // 種子 7：src.html 的 hash(i, n) 乘以 2 的 32 次方
        let noise = LandNoise(seed: 7)
        XCTAssertEqual(noise.value(0, 0), 664_163_586)
        XCTAssertEqual(noise.value(60, 41), 2_041_980_063)
        XCTAssertEqual(noise.value(-52, 90), 2_840_981_628)
        XCTAssertEqual(noise.roll(3, 9, 0), 0)
    }

    func test走過的是地沒走過的是霧外面是雲() {
        let scene = makeScene()
        guard case let .open(yard) = scene.look(river) else { return XCTFail("河應該開著") }
        XCTAssertEqual(yard.thing, .find(stream))
        XCTAssertEqual(yard.streams, [false, false, false, false])
        // 上、右、下是霧，左邊是家
        XCTAssertEqual(yard.mists, [true, true, true, false])
        guard case let .open(track) = scene.look(forest) else { return XCTFail("森林應該開著") }
        XCTAssertEqual(track.thing, .bare)
        XCTAssertEqual(scene.look(smoky), .fog(.meadow, edge: true))
        XCTAssertEqual(scene.look(LandSpot(x: -2, y: 2)), .fog(.meadow, edge: false))
        XCTAssertEqual(scene.look(LandSpot(x: 3, y: 0)), .cloud)
    }

    func test還沒給看的先蓋著散到一半就看得到地() {
        var scene = makeScene()
        scene.veil = [river: 0]
        XCTAssertTrue(scene.hasShut)
        XCTAssertEqual(scene.look(river), .fog(.river, edge: true))
        // 只靠它露出來的那格也退回更裡面的霧
        XCTAssertFalse(scene.isEdge(smoky))
        scene.veil = [river: 0.5]
        XCTAssertFalse(scene.hasShut)
        XCTAssertTrue(scene.isShown(river))
    }

    func test散開的霧越來越少散完就沒有() {
        let mist = LandInks.scene(dark: false)[.mist]
        var left: [Int] = []
        for share in [0.01, 0.5, 1] {
            var scene = makeScene()
            scene.veil = [river: share]
            let painter = LandLivePainter(scene: scene, window: makeWindow(), dark: false)
            left.append(painter.paper(frame: 0).dots.filter { $0 == mist }.count)
        }
        XCTAssertGreaterThan(left[0], left[1])
        XCTAssertGreaterThan(left[1], 0)
        XCTAssertEqual(left[2], 0)
    }

    func test地面那張塗滿會動的那張是透明底() {
        let scene = makeScene()
        let inks = LandInks.scene(dark: false)
        let plate = LandPlate(scene, window: makeWindow())
        let ground = LandPlates.paper(plate, dark: false)
        XCTAssertEqual(ground.wide, 7 * Land.side)
        XCTAssertFalse(ground.dots.contains(0))
        XCTAssertTrue(tones(ground, river).contains(inks[.water]))
        XCTAssertTrue(tones(ground, forest).contains(inks[.track]))
        XCTAssertFalse(tones(ground, smoky).contains(inks[.smoke]))
        let live = LandLivePainter(scene: scene, window: makeWindow(), dark: false).paper(frame: 0)
        XCTAssertTrue(tones(live, smoky).contains(inks[.smoke]))
        XCTAssertEqual(tones(live, LandSpot(x: -3, y: -3)), [0])
    }

    func test選了目標畫框還有蓋著的就先不畫() {
        var scene = makeScene()
        let far = LandSpot(x: -2, y: 2)
        scene.target = far
        scene.next = LandSpot(x: -1, y: 0)
        let gold = LandInks.scene(dark: false)[.gold]
        let shown = LandLivePainter(scene: scene, window: makeWindow(), dark: false)
        XCTAssertTrue(tones(shown.paper(frame: 0), far).contains(gold))
        XCTAssertTrue(tones(shown.paper(frame: 0), LandSpot(x: -2, y: 1)).contains(gold))
        scene.veil = [river: 0]
        let hidden = LandLivePainter(scene: scene, window: makeWindow(), dark: false)
        XCTAssertEqual(tones(hidden.paper(frame: 0), far), [0])
    }

    func test旗子從手上的東西認得() {
        XCTAssertNil(makeScene().flag)
        XCTAssertEqual(makeScene().look(.home), .open(LandYard(
            bio: .meadow,
            thing: .home(nil),
            way: nil,
            streams: [false, true, false, false],
            mists: [false, false, true, true]
        )))
    }

    func test畫面編號不會是負的也不會超過一輪() {
        for seconds in [-1e12, -0.1, 0, 7e8, 1e15] {
            let frame = LandClock.frame(Date(timeIntervalSinceReferenceDate: seconds))
            XCTAssertTrue((0 ..< Land.frameLap).contains(frame), "\(seconds)")
        }
        let now = Date(timeIntervalSinceReferenceDate: 788_000_000)
        let next = LandClock.frame(now.addingTimeInterval(Land.beat))
        XCTAssertEqual(next, (LandClock.frame(now) + 1) % Land.frameLap)
        // 每一種循環都整除，從頭來的時候才不會跳一下
        let laps = [Land.slow * Land.slow, Land.smokeLap, Land.glowLap, Land.blinkLap]
        for lap in laps + [Land.slow * Land.tuneHop, Land.ringLap * 2] {
            XCTAssertEqual(Land.frameLap % lap, 0, "\(lap)")
        }
    }

    func test壞的大小不會要一大塊記憶體() {
        let empty = LandWindow(top: .home, columns: -3, rows: 0)
        XCTAssertTrue(empty.spots.isEmpty)
        XCTAssertNil(empty.paper.image())
        let huge = LandWindow(top: .home, columns: 1_000_000, rows: 2)
        XCTAssertEqual(huge.columns, Land.mostCells)
    }

    @MainActor
    func test同樣的地面拿同一張圖而且只留幾張() throws {
        let plates = LandPlates()
        let plate = LandPlate(makeScene(), window: makeWindow())
        let first = try XCTUnwrap(plates.image(plate, dark: false))
        XCTAssertEqual(first.width, 7 * Land.side)
        XCTAssertTrue(plates.image(plate, dark: false) === first)
        XCTAssertFalse(plates.image(plate, dark: true) === first)
        for seed in 100 ..< 120 {
            var other = plate
            other.seed = UInt32(seed)
            _ = plates.image(other, dark: false)
        }
        XCTAssertEqual(plates.count, Land.plateMost)
    }
}
