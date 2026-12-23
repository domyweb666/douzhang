@testable import Douzhang
import XCTest

/// 出門與湊東西的圖：24 樣發現、6 樣紀念物、28 樣湊出來的、四種地形、紮營、人影與泡泡，
/// 格式對而且彼此不一樣。
final class PixelFindTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private var finds: [PixelSprite] {
        TripFind.all.map { PixelArt.find($0) }
    }

    private var keeps: [PixelSprite] {
        TripKeep.allCases.map { PixelArt.keep($0) }
    }

    private var mixes: [PixelSprite] {
        MixKind.allCases.map { PixelArt.made($0) }
    }

    private var items: [PixelSprite] {
        finds + keeps + mixes
    }

    private var everything: [PixelSprite] {
        items + PixelArtPlaces.all + PixelArtTrek.all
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

    func test東西的尺寸站得進一格() {
        for sprite in items + [PixelArt.camp()] {
            XCTAssertLessThanOrEqual(sprite.width, Tokens.Land.thingWide, note(sprite))
            XCTAssertLessThanOrEqual(sprite.height, Tokens.Land.thingTall, note(sprite))
        }
        for bio in LandBio.allCases {
            XCTAssertLessThanOrEqual(PixelArt.bio(bio).width, 18, bio.rawValue)
            XCTAssertLessThanOrEqual(PixelArt.bio(bio).height, 14, bio.rawValue)
        }
    }

    func test每一樣都有圖而且沒有重複() {
        XCTAssertEqual(finds.count, 24)
        XCTAssertEqual(keeps.count, 6)
        XCTAssertEqual(mixes.count, 28)
        for place in TripPlace.allCases {
            XCTAssertEqual(PixelArt.finds[place]?.count, 8, place.rawValue)
            XCTAssertNotNil(PixelArt.places[place], place.rawValue)
        }
        for keep in TripKeep.allCases {
            XCTAssertNotNil(PixelArt.keeps[keep], keep.rawValue)
        }
        for kind in MixKind.allCases {
            XCTAssertNotNil(PixelArt.mixes[kind], kind.rawValue)
        }
        let bios = LandBio.allCases.map { PixelArt.bio($0) }
        let pictures = items + bios + [PixelArt.camp(), PixelArt.item(.fire)]
        XCTAssertEqual(Set(pictures.map(\.rows)).count, 24 + 6 + 28 + 4 + 2)
    }

    func test湊出來的跟部落裡的圖都不一樣() {
        let village = Set(PixelArt.all.map(\.rows))
        for kind in MixKind.allCases {
            XCTAssertFalse(village.contains(PixelArt.made(kind).rows), kind.rawValue)
        }
    }

    func test編號對到的是那張圖() {
        let table: [(TripItem, PixelSprite)] = [
            (.fire, PixelArtScenery.campfire),
            (.find(TripFind(place: .river, number: 1)), PixelArtFindsRiver.berries),
            (.find(TripFind(place: .river, number: 6)), PixelArtFindsRiver.prow),
            (.find(TripFind(place: .river, number: 8)), PixelArtFindsRiver.catfish),
            (.find(TripFind(place: .forest, number: 1)), PixelArtFindsForest.dog),
            (.find(TripFind(place: .forest, number: 2)), PixelArtFindsForest.traveler),
            (.find(TripFind(place: .forest, number: 3)), PixelArtFindsForest.fruitTree),
            (.find(TripFind(place: .mountain, number: 3)), PixelArtFindsMountain.blueStone),
            (.find(TripFind(place: .mountain, number: 5)), PixelArtFindsMountain.plume),
            (.find(TripFind(place: .mountain, number: 8)), PixelArtFindsMountain.hotSpring),
            (.keep(.blade), PixelArtKeeps.blade),
            (.keep(.riverFlag), PixelArtKeeps.riverFlag),
            (.made(.chick), PixelArtKeeps.chick),
            (.made(.wheel), PixelArtMixes.wheel),
            (.made(.watchtower), PixelArtMixes.lighthouse),
        ]
        for (item, sprite) in table {
            XCTAssertEqual(PixelArt.item(item), sprite, item.id)
        }
    }

    func test每樣東西有外框加至少三個顏色() {
        for sprite in items {
            let used = Set(sprite.rows.joined()).subtracting([art.clearKey])
            XCTAssertTrue(used.contains("k"), note(sprite))
            XCTAssertGreaterThanOrEqual(used.count, 4, note(sprite))
        }
    }

    func test小圖置中不會被切每張一格一樣大() {
        let size = CGSize(width: 54, height: 54)
        for sprite in items + PixelArtPlaces.all {
            let spot = PixelTripIcon.spot(sprite, size: size, displayScale: 3)
            XCTAssertEqual(spot.unit, 9, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.x, 0, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.y, 0, note(sprite))
            XCTAssertLessThanOrEqual(spot.x + sprite.width * spot.unit, 162, note(sprite))
            XCTAssertLessThanOrEqual(spot.y + sprite.height * spot.unit, 162, note(sprite))
        }
    }
}
