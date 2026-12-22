@testable import Douzhang
import XCTest

/// 出門探險的圖：24 樣發現、13 樣紀念物、3 個地點、紮營、人影與泡泡，格式對而且彼此不一樣。
final class PixelFindTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private var finds: [PixelSprite] {
        TripFind.all.map { PixelArt.find($0) }
    }

    private var keeps: [PixelSprite] {
        TripKeep.allCases.map { PixelArt.keep($0) }
    }

    private var everything: [PixelSprite] {
        finds + keeps + PixelArtPlaces.all + PixelArtTrek.all
    }

    private func note(_ sprite: PixelSprite) -> String {
        sprite.rows.joined(separator: "/")
    }

    func test每張圖每一行一樣寬而且只用色盤的字() {
        let known = Set(art.palette.keys).union([art.clearKey])
        for sprite in everything {
            XCTAssertGreaterThan(sprite.width, 0, note(sprite))
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], note(sprite))
            XCTAssertEqual(Set(sprite.rows.joined()).subtracting(known), [], note(sprite))
        }
    }

    func test發現與紀念物的尺寸不超過一份() {
        for sprite in finds + keeps + [PixelArt.camp()] {
            XCTAssertLessThanOrEqual(sprite.width, art.shelfSlot, note(sprite))
            XCTAssertLessThanOrEqual(sprite.height, art.shelfTall, note(sprite))
        }
        for place in TripPlace.allCases {
            XCTAssertLessThanOrEqual(PixelArt.place(place).width, 18, place.rawValue)
            XCTAssertLessThanOrEqual(PixelArt.place(place).height, 14, place.rawValue)
        }
    }

    func test二十四樣發現十三樣紀念物都有圖而且沒有重複() {
        XCTAssertEqual(finds.count, 24)
        XCTAssertEqual(keeps.count, 13)
        for place in TripPlace.allCases {
            XCTAssertEqual(PixelArt.finds[place]?.count, 8, place.rawValue)
            XCTAssertNotNil(PixelArt.places[place], place.rawValue)
        }
        for keep in TripKeep.allCases {
            XCTAssertNotNil(PixelArt.keeps[keep], keep.rawValue)
        }
        let places = TripPlace.allCases.map { PixelArt.place($0) }
        let pictures = finds + keeps + places + [PixelArt.camp()]
        XCTAssertEqual(Set(pictures.map(\.rows)).count, 24 + 13 + 3 + 1)
    }

    func test編號對到的是那張圖() {
        let table: [(String, PixelSprite)] = [
            ("river-1", PixelArtFindsRiver.berries),
            ("river-6", PixelArtFindsRiver.prow),
            ("river-8", PixelArtFindsRiver.catfish),
            ("forest-1", PixelArtFindsForest.dog),
            ("forest-2", PixelArtFindsForest.traveler),
            ("forest-3", PixelArtFindsForest.fruitTree),
            ("mountain-5", PixelArtFindsMountain.plume),
            ("mountain-3", PixelArtFindsMountain.blueStone),
            ("mountain-8", PixelArtFindsMountain.hotSpring),
            ("keep-blade", PixelArtKeeps.blade),
            ("keep-jar", PixelArtKeeps.jar),
            ("keep-chick", PixelArtKeeps.chick),
            ("keep-riverFlag", PixelArtKeeps.riverFlag),
        ]
        for (id, sprite) in table {
            XCTAssertEqual(TripItem(id: id).map { PixelArt.item($0) }, sprite, id)
        }
    }

    func test每張發現與紀念物有外框加至少三個顏色() {
        for sprite in finds + keeps {
            let used = Set(sprite.rows.joined()).subtracting([art.clearKey])
            XCTAssertTrue(used.contains("k"), note(sprite))
            XCTAssertGreaterThanOrEqual(used.count, 4, note(sprite))
        }
    }

    func test小圖置中不會被切每張一格一樣大() {
        let size = CGSize(width: 54, height: 54)
        for sprite in finds + keeps + PixelArtPlaces.all {
            let spot = PixelTripIcon.spot(sprite, size: size, displayScale: 3)
            XCTAssertEqual(spot.unit, 9, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.x, 0, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.y, 0, note(sprite))
            XCTAssertLessThanOrEqual(spot.x + sprite.width * spot.unit, 162, note(sprite))
            XCTAssertLessThanOrEqual(spot.y + sprite.height * spot.unit, 162, note(sprite))
        }
    }
}
