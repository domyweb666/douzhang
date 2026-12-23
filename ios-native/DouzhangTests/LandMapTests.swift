@testable import Douzhang
import XCTest

/// 地圖怎麼產生。答案紅了就是有人改到產生規則：別人走過的地方會換掉，要改回程式。
final class LandMapTests: XCTestCase {
    private let spots = (-5 ... 5).flatMap { south in
        (-5 ... 5).map { LandSpot(x: $0, y: south) }
    }

    private func land(_ tile: LandTile?) -> Character {
        switch tile?.bio {
        case .meadow: "m"
        case .river: "r"
        case .forest: "f"
        case .mountain: "h"
        case nil: "?"
        }
    }

    private func thing(_ tile: LandTile?) -> Character {
        switch tile?.kind {
        case .home: "#"
        case .base: "^"
        case .track: "*"
        case .sight: "."
        case let .find(find):
            TripFind.all.firstIndex(of: find).map { Array("abcdefghijklmnopqrstuvwx")[$0] } ?? "?"
        case nil: "?"
        }
    }

    func test地圖跟存好的答案一字不差() {
        XCTAssertFalse(LandAnswer.all.isEmpty)
        for answer in LandAnswer.all {
            let map = LandMaker.make(answer.seed)
            let tiles = spots.map { map.tiles[$0] }
            XCTAssertEqual(map.seed, answer.seed)
            XCTAssertEqual(map.tiles.count, spots.count)
            XCTAssertEqual(String(tiles.map(land)), answer.lands.joined(), "\(answer.seed)")
            XCTAssertEqual(String(tiles.map(thing)), answer.things.joined(), "\(answer.seed)")
            let rolls = tiles.enumerated().reduce(0) { sum, item in
                sum + (item.element?.roll ?? 0) * (item.offset + 1)
            }
            XCTAssertEqual(rolls, answer.rolls, "\(answer.seed)")
        }
    }

    /// 一萬個種子在寫的時候用另一份程式對過；這裡少跑一點，每次檢查才不會等太久。
    func test兩千個種子都合規格() {
        for seed in UInt32(1) ... 2000 {
            let tiles = LandMaker.make(seed).tiles
            guard tiles.count == spots.count else {
                return XCTFail("產生不出地圖 \(seed)")
            }
            let bases = tiles.filter { $0.value.kind == .base }.map(\.key)
            var finds: [TripFind: LandSpot] = [:]
            for (spot, tile) in tiles {
                if case let .find(find) = tile.kind {
                    finds[find] = spot
                    XCTAssertEqual(tile.bio.place, find.place)
                }
            }
            XCTAssertEqual(Set(finds.keys), Set(LandMaker.fixed.keys), "\(seed)")
            XCTAssertEqual(finds[LandMaker.traveler]?.gap(.home), 1, "\(seed)")
            XCTAssertTrue(isApart(Array(finds.values), by: 2), "\(seed)")
            XCTAssertEqual(bases.count, 4, "\(seed)")
            XCTAssertTrue(isApart(bases, by: 5), "\(seed)")
            XCTAssertTrue(bases.allSatisfy { $0.gap(.home) >= 3 }, "\(seed)")
        }
    }

    private func isApart(_ list: [LandSpot], by gap: Int) -> Bool {
        list.allSatisfy { one in
            list.allSatisfy { $0 == one || $0.gap(one) >= gap }
        }
    }

    func test換種子再換回來一樣() {
        let first = LandMaker.map(7)
        XCTAssertNotEqual(LandMaker.map(8), first)
        XCTAssertEqual(LandMaker.map(7), first)
        XCTAssertEqual(LandMaker.make(7), first)
    }

    func test走幾格看分鐘() {
        let steps = [9, 9.9, 10, 44.9, 45, 69, 70, 94, 95, 180, 1e300].map {
            LandRule.steps(minutes: $0)
        }
        XCTAssertEqual(steps, [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4])
        for odd in [Double.nan, -30, 0] {
            XCTAssertEqual(LandRule.steps(minutes: odd), 0)
        }
    }
}
