@testable import Douzhang
import XCTest

/// 遊戲層用程式畫的像素圖：每張圖的格式對，18 棟、小東西、精怪、村民的姿勢都拿得到圖。
final class PixelArtTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    func test每張圖每一行一樣寬而且不超過十六格() {
        XCTAssertFalse(PixelArt.all.isEmpty)
        for sprite in PixelArt.all {
            let name = sprite.rows.joined(separator: "/")
            XCTAssertFalse(sprite.rows.isEmpty, name)
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], name)
            XCTAssertGreaterThan(sprite.width, 0, name)
            XCTAssertLessThanOrEqual(sprite.width, art.spriteSide, name)
            XCTAssertLessThanOrEqual(sprite.height, art.spriteSide, name)
        }
    }

    func test用到的字都在色盤裡() {
        let known = Set(art.palette.keys).union([art.clearKey])
        for sprite in PixelArt.all {
            let used = Set(sprite.rows.joined())
            XCTAssertEqual(used.subtracting(known), [], sprite.rows.joined(separator: "/"))
        }
        XCTAssertNotNil(art.palette[art.tagKey])
        XCTAssertNotNil(art.palette[art.tagShadeKey])
    }

    func test六位神各三棟十八棟都不一樣() {
        var seen: Set<[String]> = []
        for god in TribeGod.allCases {
            XCTAssertEqual(PixelArt.buildings[god]?.count, TribeRule.tiers, god.rawValue)
            for tier in 1 ... TribeRule.tiers {
                seen.insert(PixelArt.building(god, tier: tier).rows)
            }
        }
        XCTAssertEqual(seen.count, TribeGod.allCases.count * TribeRule.tiers)
    }

    func test每棟建築都帶標籤色() {
        for (god, line) in PixelArt.buildings {
            for sprite in line {
                XCTAssertTrue(sprite.rows.joined().contains(art.tagKey), god.rawValue)
            }
        }
    }

    func test第幾棟超出範圍拉回最近的一棟() {
        XCTAssertEqual(PixelArt.building(.forge, tier: 0), PixelArtForge.axe)
        XCTAssertEqual(PixelArt.building(.forge, tier: 9), PixelArtForge.workshop)
        XCTAssertEqual(PixelArt.building(.nameless, tier: 2), PixelArtNameless.longhouse)
    }

    func test兩種精怪與儀式都有圖() {
        for kind in TribeSpiritKind.allCases {
            XCTAssertNotNil(PixelArt.spirit(kind), kind.rawValue)
            XCTAssertNotNil(PixelArt.ritual(kind), kind.rawValue)
            XCTAssertNotEqual(PixelArt.spirit(kind), PixelArt.ritual(kind), kind.rawValue)
        }
    }

    func test三個時代都有佈景與天地的顏色() {
        for era in TribeEra.allCases {
            XCTAssertNotNil(PixelArtScenery.decors[era], "\(era)")
            XCTAssertNotNil(art.looks[era], "\(era)")
        }
    }

    func test六位神都有小東西而且六張都不一樣() {
        var seen: Set<[String]> = []
        for god in TribeGod.allCases {
            let small = PixelArt.smalls[god]
            XCTAssertNotNil(small, god.rawValue)
            XCTAssertEqual(PixelArt.thing(god, tier: 0), small, god.rawValue)
            seen.insert(PixelArt.thing(god, tier: 0).rows)
            for tier in 1 ... TribeRule.tiers {
                let note = "\(god.rawValue) \(tier)"
                let house = PixelArt.building(god, tier: tier)
                XCTAssertEqual(PixelArt.thing(god, tier: tier), house, note)
                XCTAssertNotEqual(PixelArt.thing(god, tier: tier), small, note)
            }
        }
        XCTAssertEqual(seen.count, TribeGod.allCases.count)
        XCTAssertEqual(PixelArt.thing(.forge, tier: 0), PixelArtScenery.rock)
        XCTAssertEqual(PixelArt.thing(.earth, tier: 0), PixelArtScenery.wheat)
    }

    func test皮帳跟小屋不是同一張圖騰也不是大旗() {
        XCTAssertNotEqual(PixelArt.thing(.strength, tier: 0), PixelArtNameless.hut)
        XCTAssertNotEqual(PixelArt.thing(.wisdom, tier: 0), PixelArtScenery.standard)
        // 這三樣跟著標籤色走，至少帶一格標籤色
        for sprite in [PixelArtSmalls.totem, PixelArtSmalls.tent, PixelArtSmalls.pot] {
            XCTAssertTrue(sprite.rows.joined().contains(art.tagKey))
        }
    }

    func test村民舉手彎腰跟站著同寬而且看得出差別() {
        for index in 0 ..< 2 {
            let stand = PixelArt.folk(index, pose: .walk)
            let raise = PixelArt.folk(index, pose: .raise)
            let bow = PixelArt.folk(index, pose: .bow)
            XCTAssertEqual(raise.width, stand.width, "\(index)")
            XCTAssertEqual(bow.width, stand.width, "\(index)")
            // 腳對齊著畫：舉手那格比站著高、彎腰那格比站著矮，來回換才看得出在拜
            XCTAssertGreaterThan(raise.height, stand.height, "\(index)")
            XCTAssertLessThan(bow.height, stand.height, "\(index)")
            // 腳那兩列不變，換姿勢時腳才不會跳
            XCTAssertEqual(raise.rows.suffix(2), stand.rows.suffix(2), "\(index)")
            XCTAssertEqual(bow.rows.suffix(2), stand.rows.suffix(2), "\(index)")
        }
        XCTAssertEqual(PixelArt.folk(0, pose: .walk), PixelArtSpirits.villager)
        XCTAssertEqual(PixelArt.folk(1, pose: .walk), PixelArtSpirits.farmer)
        XCTAssertEqual(PixelArt.folk(2, pose: .raise), PixelArtPoses.villagerRaise)
        XCTAssertEqual(PixelArt.folk(3, pose: .bow), PixelArtPoses.farmerBow)
    }

    func test蓋到幾成畫幾列() {
        let sprite = PixelSprite(["aaaa", "bbbb", "cccc", "dddd"])
        XCTAssertEqual([0, 0.01, 0.5, 0.99, 1].map(sprite.rowsUp), [0, 1, 2, 3, 4])
        XCTAssertEqual(sprite.lower(0.5).rows, ["cccc", "dddd"])
        XCTAssertEqual(sprite.lower(0).height, 0)
        XCTAssertEqual(sprite.lower(1), sprite)
    }

    func test同色連著的格子併成一段() {
        let sprite = PixelSprite(["..gg.b", "kkkkkk", "......"])
        XCTAssertEqual(sprite.width, 6)
        XCTAssertEqual(sprite.height, 3)
        XCTAssertEqual(sprite.runs, [
            PixelRun(row: 0, col: 2, length: 2, key: "g"),
            PixelRun(row: 0, col: 5, length: 1, key: "b"),
            PixelRun(row: 1, col: 0, length: 6, key: "k"),
        ])
    }

    func test小圖放在方塊正中間() {
        let spot = PixelIcon.spot(
            PixelArtNameless.longhouse,
            size: CGSize(width: 40, height: 40),
            displayScale: 3
        )
        XCTAssertEqual(spot, PixelSpot(x: 4, y: 28, unit: 7))
    }
}
