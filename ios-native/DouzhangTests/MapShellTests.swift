@testable import Douzhang
import XCTest

final class MapShellTests: XCTestCase {
    func testAmounts() {
        let full = MapShellLand(.full)
        XCTAssertEqual(full.tiles.count { $0.ground.canOpen }, MapShell.openable)
        XCTAssertEqual(full.count(.mine), 455)
        XCTAssertEqual(full.count(.blue) + full.count(.red), 273)
        XCTAssertEqual(MapShellLand(.usual).count(.mine), 236)
        XCTAssertEqual(MapWalker.crowd(.full).count, 36)
    }

    func testHomeIsAlwaysMine() {
        for load in MapLoad.allCases {
            let land = MapShellLand(load)
            for row in 12 ..< 18 {
                for col in 11 ..< 17 {
                    XCTAssertEqual(land.tiles[row * MapShell.cols + col].owner, .mine)
                }
            }
            let houses = land.tiles.count { tile in
                if case .house = tile.thing {
                    return true
                }
                return false
            }
            XCTAssertEqual(houses, 30)
        }
    }

    func testOpenOnlyWildLand() throws {
        var land = MapShellLand(.usual)
        let wild = try XCTUnwrap(land.tiles.firstIndex {
            $0.owner == .nobody && $0.ground.canOpen
        })
        XCTAssertTrue(land.open(wild))
        XCTAssertFalse(land.open(wild))
        let water = try XCTUnwrap(land.tiles.firstIndex { $0.ground == .water })
        XCTAssertFalse(land.open(water))
        XCTAssertFalse(land.open(-1))
    }

    func testTileUnderFinger() {
        XCTAssertEqual(MapShell.tile(x: 0, y: 0), 0)
        XCTAssertEqual(MapShell.tile(x: 20, y: 17), 31)
        XCTAssertNil(MapShell.tile(x: -0.5, y: 3))
        XCTAssertNil(MapShell.tile(x: 600, y: 3))
    }

    func testZoomStopsAreWholePixels() {
        for scale in [2.0, 3.0] {
            for stop in MapShellZoom.stops(displayScale: scale) {
                XCTAssertEqual(stop * scale, (stop * scale).rounded(), accuracy: 0.0001)
            }
        }
        XCTAssertEqual(MapShellZoom.stops(displayScale: 2), [1, 2, 3, 4])
        XCTAssertEqual(MapShellZoom.nearest(2.3, displayScale: 3), 2)
        XCTAssertEqual(MapShellZoom.nearest(9, displayScale: 3), 4)
        XCTAssertEqual(MapShellZoom.next(2, up: true, displayScale: 3), 3)
        XCTAssertEqual(MapShellZoom.next(4, up: true, displayScale: 3), 4)
        XCTAssertEqual(MapShellZoom.next(1, up: false, displayScale: 2), 1)
    }

    func testWalkersStayOnTheMap() {
        for walker in MapWalker.crowd(.full) {
            for tick in 0 ..< 400 {
                let pose = walker.pose(at: Double(tick) * 0.37)
                XCTAssertTrue((0 ..< MapShell.wide).contains(pose.x))
                XCTAssertTrue((1 ... MapShell.tall).contains(pose.foot))
            }
        }
    }
}
