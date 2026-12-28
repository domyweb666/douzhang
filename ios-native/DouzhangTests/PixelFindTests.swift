@testable import Douzhang
import XCTest

/// 以前村民帶回來的東西的圖與字（留給開包用）：24 樣發現、6 樣紀念物，
/// 格式對而且彼此不一樣。
final class PixelFindTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private var finds: [PixelSprite] {
        TripFind.all.map { PixelArt.find($0) }
    }

    private var keeps: [PixelSprite] {
        TripKeep.allCases.map { PixelArt.keep($0) }
    }

    private var items: [PixelSprite] {
        finds + keeps
    }

    private func note(_ sprite: PixelSprite) -> String {
        sprite.rows.joined(separator: "/")
    }

    func test每張圖每一行一樣寬而且只用色盤的字() {
        let known = Set(art.palette.keys).union([art.clearKey])
        for sprite in items {
            XCTAssertGreaterThan(sprite.width, 0, note(sprite))
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], note(sprite))
            XCTAssertEqual(Set(sprite.rows.joined()).subtracting(known), [], note(sprite))
        }
    }

    func test東西最寬十六最高十二() {
        for sprite in items {
            XCTAssertLessThanOrEqual(sprite.width, 16, note(sprite))
            XCTAssertLessThanOrEqual(sprite.height, 12, note(sprite))
        }
    }

    func test每一樣都有圖而且沒有重複() {
        XCTAssertEqual(finds.count, 24)
        XCTAssertEqual(keeps.count, 6)
        for place in TripPlace.allCases {
            XCTAssertEqual(PixelArt.finds[place]?.count, 8, place.rawValue)
        }
        for keep in TripKeep.allCases {
            XCTAssertNotNil(PixelArt.keeps[keep], keep.rawValue)
        }
        XCTAssertEqual(Set(items.map(\.rows)).count, 24 + 6)
        XCTAssertFalse(items.contains(PixelArtScenery.campfire))
    }

    func test每一樣都有名字與那句話而且沒有重複() {
        let names = TripFind.all.map { WordsTrip.name($0) }
            + TripKeep.allCases.map { WordsTrip.name($0) }
        let lines = TripFind.all.map { WordsTrip.line($0) }
            + TripKeep.allCases.map { WordsTrip.line($0) }
        XCTAssertFalse(names.contains(""))
        XCTAssertFalse(lines.contains(""))
        XCTAssertEqual(Set(names).count, 30)
        XCTAssertEqual(Set(lines).count, 30)
        let tree = TripFind(place: .forest, number: 3)
        XCTAssertEqual(WordsTrip.name(tree), "老果樹")
        XCTAssertEqual(WordsTrip.line(tree), "砍開藤蔓才看到它，還在結果子。")
    }

    func test編號對到的是那張圖() {
        let table: [(TripFind, PixelSprite)] = [
            (TripFind(place: .river, number: 1), PixelArtFindsRiver.berries),
            (TripFind(place: .river, number: 6), PixelArtFindsRiver.prow),
            (TripFind(place: .river, number: 8), PixelArtFindsRiver.catfish),
            (TripFind(place: .forest, number: 1), PixelArtFindsForest.dog),
            (TripFind(place: .forest, number: 2), PixelArtFindsForest.traveler),
            (TripFind(place: .forest, number: 3), PixelArtFindsForest.fruitTree),
            (TripFind(place: .mountain, number: 3), PixelArtFindsMountain.blueStone),
            (TripFind(place: .mountain, number: 5), PixelArtFindsMountain.plume),
            (TripFind(place: .mountain, number: 8), PixelArtFindsMountain.hotSpring),
        ]
        for (find, sprite) in table {
            XCTAssertEqual(PixelArt.find(find), sprite, find.id)
        }
        XCTAssertEqual(PixelArt.keep(.blade), PixelArtKeeps.blade)
        XCTAssertEqual(PixelArt.keep(.riverFlag), PixelArtKeeps.riverFlag)
    }

    func test每樣東西有外框加至少三個顏色() {
        for sprite in items {
            let used = Set(sprite.rows.joined()).subtracting([art.clearKey])
            XCTAssertTrue(used.contains("k"), note(sprite))
            XCTAssertGreaterThanOrEqual(used.count, 4, note(sprite))
        }
    }
}
