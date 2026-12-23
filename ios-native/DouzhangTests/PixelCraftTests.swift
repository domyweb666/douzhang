@testable import Douzhang
import XCTest

/// 九棟新建築與 14 樣客人的東西：格式對、站得進位子，彼此與現有的圖都不一樣。
final class PixelCraftTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private var crafts: [PixelSprite] {
        CraftKind.allCases.map { PixelArt.craft($0) }
    }

    private var goodies: [PixelSprite] {
        (0 ..< GuestRule.count).map { PixelArt.goody($0) }
    }

    private var fresh: [PixelSprite] {
        crafts + goodies
    }

    /// 這批之前就有的圖
    private var older: [PixelSprite] {
        let finds = TripFind.all.map { PixelArt.find($0) }
        let keeps = TripKeep.allCases.map { PixelArt.keep($0) }
        let mixes = MixKind.allCases.map { PixelArt.made($0) }
        return PixelArt.all + finds + keeps + mixes + PixelArtPlaces.all + PixelArtTrek.all
    }

    private func note(_ sprite: PixelSprite) -> String {
        sprite.rows.joined(separator: "/")
    }

    /// 腳對齊、左右置中之後，兩張塗到的格子裡有幾成是同一個顏色
    private func likeness(_ left: [[Int]: Character], _ right: [[Int]: Character]) -> Double {
        let same = left.filter { right[$0.key] == $0.value }.count
        let both = Set(left.keys).union(right.keys).count
        return both > 0 ? Double(same) / Double(both) : 0
    }

    private func cells(_ sprite: PixelSprite) -> [[Int]: Character] {
        var found: [[Int]: Character] = [:]
        for (row, text) in sprite.rows.enumerated() {
            for (col, key) in text.enumerated() where key != art.clearKey {
                found[[col - sprite.width / 2, row - sprite.height]] = key
            }
        }
        return found
    }

    func test每張圖每一行一樣寬而且只用色盤的字() {
        // 這些東西什麼標籤的物資都收，不能跟著標籤換色
        let tags: Set<Character> = [art.tagKey, art.tagShadeKey]
        let known = Set(art.palette.keys).union([art.clearKey]).subtracting(tags)
        for sprite in fresh {
            XCTAssertGreaterThan(sprite.width, 0, note(sprite))
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], note(sprite))
            XCTAssertEqual(Set(sprite.rows.joined()).subtracting(known), [], note(sprite))
        }
    }

    func test每張有外框加至少三個顏色() {
        for sprite in fresh {
            let used = Set(sprite.rows.joined()).subtracting([art.clearKey])
            XCTAssertTrue(used.contains("k"), note(sprite))
            XCTAssertGreaterThanOrEqual(used.count, 4, note(sprite))
        }
    }

    func test建築放得進一塊地() {
        for kind in CraftKind.allCases {
            let sprite = PixelArt.craft(kind)
            XCTAssertLessThanOrEqual(sprite.width, art.spriteWide, kind.rawValue)
            XCTAssertLessThanOrEqual(sprite.height, art.spriteTall, kind.rawValue)
        }
    }

    func test客人的東西最寬16最高12只有旗子與樹可以到16() {
        // 沒有字的旗子、剪尖的樹、光禿禿的樹；空心的樹高 13
        let tall: Set<Int> = [6, 7, 10, 13]
        for who in 0 ..< GuestRule.count {
            let sprite = PixelArt.goody(who)
            XCTAssertLessThanOrEqual(sprite.width, 16, "\(who)")
            XCTAssertLessThanOrEqual(sprite.height, tall.contains(who) ? 16 : 12, "\(who)")
        }
    }

    func test二十三張彼此與現有的圖都不一樣() {
        XCTAssertEqual(PixelArtCrafts.all.count, CraftKind.allCases.count)
        XCTAssertEqual(PixelArtGoodies.all.count, GuestRule.count)
        XCTAssertEqual(crafts, PixelArtCrafts.all)
        XCTAssertEqual(Set(fresh.map(\.rows)).count, 23)
        XCTAssertTrue(Set(older.map(\.rows)).isDisjoint(with: fresh.map(\.rows)))
    }

    func test二十三張跟哪一張都不會幾乎一樣() {
        let all = fresh + older
        let painted = all.map { cells($0) }
        for index in fresh.indices {
            for other in all.indices where other > index {
                let same = likeness(painted[index], painted[other])
                XCTAssertLessThan(same, 0.5, note(all[index]) + " " + note(all[other]))
            }
        }
    }

    func test超出範圍不會當掉() {
        XCTAssertEqual(PixelArt.goody(-1), PixelArt.camp())
        XCTAssertEqual(PixelArt.goody(GuestRule.count), PixelArt.camp())
        XCTAssertEqual(PixelArt.camp(level: -1), PixelArtSmalls.tent)
        XCTAssertEqual(PixelArt.camp(level: 0), PixelArtSmalls.tent)
        XCTAssertEqual(PixelArt.camp(level: 1), PixelArtNameless.hut)
        XCTAssertEqual(PixelArt.camp(level: 2), PixelArtNameless.stonehouse)
        XCTAssertEqual(PixelArt.camp(level: 9), PixelArtNameless.stonehouse)
    }

    func test小圖置中不會被切每張一格一樣大() {
        let size = CGSize(width: 60, height: 60)
        let camps = (0 ... 2).map { PixelArt.camp(level: $0) }
        for sprite in fresh + camps {
            let spot = PixelThingIcon.spot(sprite, size: size, displayScale: 3)
            XCTAssertEqual(spot.unit, 9, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.x, 0, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.y, 0, note(sprite))
            XCTAssertLessThanOrEqual(spot.x + sprite.width * spot.unit, 180, note(sprite))
            XCTAssertLessThanOrEqual(spot.y + sprite.height * spot.unit, 180, note(sprite))
        }
    }
}
