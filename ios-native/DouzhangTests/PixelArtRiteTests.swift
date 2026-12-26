@testable import Douzhang
import XCTest

/// 側面的村民（四種長相各八格）與六種物資小包。
final class PixelArtRiteTests: XCTestCase {
    func test每一列一樣寬字都在色盤裡() {
        let art = Tokens.TribeArt.self
        let known = Set(art.palette.keys).union([art.clearKey])
        XCTAssertEqual(PixelArtRite.all.count, 38)
        for sprite in PixelArtRite.all {
            let name = sprite.rows.joined(separator: "/")
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], name)
            XCTAssertEqual(Set(sprite.rows.joined()).subtracting(known), [], name)
        }
    }

    func test同一個動作四種長相一樣大站著跑著都是八格寬() {
        XCTAssertEqual(PixelArtRite.looks.count, 4)
        for move in PixelMove.allCases {
            let looks = PixelArtRite.looks.compactMap { $0.sprite(move) }
            let isFront = [.front, .raise, .bow].contains(move)
            XCTAssertEqual(looks.count, isFront ? 0 : 4, "\(move)")
            XCTAssertLessThanOrEqual(Set(looks.map(\.width)).count, 1, "\(move)")
            XCTAssertLessThanOrEqual(Set(looks.map(\.height)).count, 1, "\(move)")
            if [.stand, .step, .runWide, .runNarrow].contains(move) {
                XCTAssertEqual(looks.first?.width, Tokens.Kneel.body, "\(move)")
            }
        }
        let widest = PixelArtRite.looks.flatMap(\.all).map(\.width).max()
        XCTAssertEqual(widest, Tokens.Kneel.widest)
    }

    func test朝左是左右翻過的翻兩次回原樣() {
        for index in 0 ..< 4 {
            let right = PixelArtRite.folk(index, move: .down, isLeft: false, kinds: 4)
            let left = PixelArtRite.folk(index, move: .down, isLeft: true, kinds: 4)
            XCTAssertNotNil(right)
            XCTAssertNotEqual(left, right)
            XCTAssertEqual(left?.mirrored, right)
        }
        let first = PixelArtRite.folk(0, move: .kneel, isLeft: false, kinds: 1)
        XCTAssertEqual(PixelArtRite.folk(5, move: .kneel, isLeft: false, kinds: 1), first)
        XCTAssertEqual(PixelArtRite.folk(0, move: .kneel, isLeft: false, kinds: 0), first)
        XCTAssertNil(PixelArtRite.folk(0, move: .raise, isLeft: false, kinds: 4))
    }

    func test六種物資都有小包一樣大() {
        for goods in TribeGoods.allCases {
            let parcel = PixelArtRite.parcels[goods]
            XCTAssertEqual(parcel?.width, Tokens.Kneel.parcelWide, goods.rawValue)
            XCTAssertEqual(parcel?.height, Tokens.Kneel.parcelTall, goods.rawValue)
        }
    }
}
