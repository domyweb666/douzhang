@testable import Douzhang
import XCTest

/// 遊戲層用程式畫的像素圖：每張圖的格式對，30 棟、小東西、精怪、佈景都拿得到圖。
/// 村民的長相與姿勢在下面的 PixelArtFolkTests。
final class PixelArtTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private func note(_ sprite: PixelSprite) -> String {
        sprite.rows.joined(separator: "/")
    }

    func test每張圖每一行一樣寬() {
        XCTAssertFalse(PixelArt.all.isEmpty)
        for sprite in PixelArt.all {
            XCTAssertFalse(sprite.rows.isEmpty, note(sprite))
            XCTAssertEqual(Set(sprite.rows.map(\.count)), [sprite.width], note(sprite))
            XCTAssertGreaterThan(sprite.width, 0, note(sprite))
        }
    }

    func test地塊上的東西放得進一塊地而且照第幾棟分級() {
        // 第 1–3 棟最高 16、第 4 棟 18、第 5 棟 20；小東西最寬 16、最高 12
        let tallest = [16, 16, 16, 18, art.spriteTall]
        for god in TribeGod.allCases {
            let small = PixelArt.thing(god, tier: 0)
            XCTAssertLessThanOrEqual(small.width, 16, god.rawValue)
            XCTAssertLessThanOrEqual(small.height, 12, god.rawValue)
            for (index, limit) in tallest.enumerated() {
                let house = PixelArt.building(god, tier: index + 1)
                let name = "\(god.rawValue) \(index + 1)"
                XCTAssertLessThanOrEqual(house.width, art.spriteWide, name)
                XCTAssertLessThanOrEqual(house.height, limit, name)
                XCTAssertLessThanOrEqual(house.height, art.spriteTall, name)
            }
        }
        XCTAssertLessThan(art.spriteWide, art.plotWide)
    }

    func test用到的字都在色盤裡() {
        let known = Set(art.palette.keys).union([art.clearKey])
        for sprite in PixelArt.all {
            let used = Set(sprite.rows.joined())
            XCTAssertEqual(used.subtracting(known), [], note(sprite))
        }
        XCTAssertNotNil(art.palette[art.tagKey])
        XCTAssertNotNil(art.palette[art.tagShadeKey])
    }

    func test第三批新加的十三個顏色都在() {
        for key in "iIaAeEqQdMhSR" {
            XCTAssertNotNil(art.palette[key], "\(key)")
        }
        XCTAssertEqual(art.palette.count, 36)
    }

    func test六位神各五棟三十棟都不一樣() {
        var seen: Set<[String]> = []
        for god in TribeGod.allCases {
            XCTAssertEqual(PixelArt.buildings[god]?.count, TribeRule.tiers, god.rawValue)
            for tier in 1 ... TribeRule.tiers {
                seen.insert(PixelArt.building(god, tier: tier).rows)
            }
        }
        XCTAssertEqual(TribeRule.tiers, 5)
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
        XCTAssertEqual(PixelArt.building(.forge, tier: 9), PixelArtForge.foundry)
        XCTAssertEqual(PixelArt.building(.nameless, tier: 2), PixelArtNameless.longhouse)
        XCTAssertEqual(PixelArt.homes, PixelArtNameless.all)
    }

    func test兩種精怪與儀式都有圖() throws {
        for kind in TribeSpiritKind.allCases {
            let first = try XCTUnwrap(PixelArt.spirit(kind), kind.rawValue)
            let ritual = try XCTUnwrap(PixelArt.ritual(kind), kind.rawValue)
            XCTAssertNotEqual(first, ritual, kind.rawValue)
            XCTAssertEqual(PixelArt.spirit(kind, step: false), first, kind.rawValue)
            XCTAssertLessThanOrEqual(first.width, 14, kind.rawValue)
            XCTAssertLessThanOrEqual(first.height, 12, kind.rawValue)
            XCTAssertLessThanOrEqual(ritual.width, 16, kind.rawValue)
            XCTAssertLessThanOrEqual(ritual.height, 16, kind.rawValue)
        }
    }

    func test精怪兩格同寬同高但不是同一張() throws {
        for kind in TribeSpiritKind.allCases {
            let first = try XCTUnwrap(PixelArt.spirit(kind), kind.rawValue)
            let other = try XCTUnwrap(PixelArt.spirit(kind, step: true), kind.rawValue)
            XCTAssertNotEqual(first, other, kind.rawValue)
            XCTAssertEqual(first.width, other.width, kind.rawValue)
            XCTAssertEqual(first.height, other.height, kind.rawValue)
        }
    }

    func test五個時代都有佈景與天地的顏色() {
        XCTAssertEqual(TribeEra.allCases.count, 5)
        for era in TribeEra.allCases {
            XCTAssertNotNil(PixelArtScenery.decors[era], "\(era)")
            XCTAssertNotNil(art.looks[era], "\(era)")
        }
        XCTAssertNotEqual(PixelArtScenery.decor(.iron), PixelArtScenery.decor(.bronze))
        XCTAssertNotEqual(PixelArtScenery.decor(.city), PixelArtScenery.decor(.iron))
        XCTAssertNotEqual(art.look(.iron), art.look(.bronze))
        XCTAssertNotEqual(art.look(.city), art.look(.iron))
    }

    func test佈景的圖都在尺寸裡() {
        XCTAssertLessThanOrEqual(PixelArtScenery.sun.width, 12)
        XCTAssertLessThanOrEqual(PixelArtScenery.sun.height, 12)
        for (era, decor) in PixelArtScenery.decors {
            if let tile = decor.tile {
                // 鋪滿的那一條：8 到 16 格寬、最高 10 格
                XCTAssertTrue((8 ... 16).contains(tile.width), "\(era)")
                XCTAssertLessThanOrEqual(tile.height, 10, "\(era)")
            }
            for prop in decor.far {
                XCTAssertLessThanOrEqual(prop.sprite.width, 40, "\(era)")
                XCTAssertLessThanOrEqual(prop.sprite.height, 24, "\(era)")
                XCTAssertTrue((0 ... 1).contains(prop.share), "\(era)")
            }
            if let other = decor.cornerAlt {
                // 右下角兩拍輪流：同寬同高，換的時候才不會跳
                XCTAssertEqual(other.width, decor.corner.width, "\(era)")
                XCTAssertEqual(other.height, decor.corner.height, "\(era)")
                XCTAssertNotEqual(other, decor.corner, "\(era)")
            }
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
                let name = "\(god.rawValue) \(tier)"
                let house = PixelArt.building(god, tier: tier)
                XCTAssertEqual(PixelArt.thing(god, tier: tier), house, name)
                XCTAssertNotEqual(PixelArt.thing(god, tier: tier), small, name)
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

    func test小圖放在方塊正中間而且最高的房子放得下() {
        // 40 點見方、一點 3 個像素＝120 像素見方
        let side = 120
        let size = CGSize(width: 40, height: 40)
        for sprite in [PixelArtNameless.longhouse, PixelArtNameless.tower, PixelArtSmalls.pot] {
            let spot = PixelIcon.spot(sprite, size: size, displayScale: 3)
            XCTAssertGreaterThanOrEqual(spot.unit, 1, note(sprite))
            XCTAssertEqual(spot.x, (side - sprite.width * spot.unit) / 2, note(sprite))
            XCTAssertEqual(spot.y, (side - sprite.height * spot.unit) / 2, note(sprite))
            // 整張都在方塊裡，不會被切
            XCTAssertGreaterThanOrEqual(spot.x, 0, note(sprite))
            XCTAssertGreaterThanOrEqual(spot.y, 0, note(sprite))
        }
    }
}

/// 村民：四種長相各四格（走路兩格、舉手、彎腰）。
final class PixelArtFolkTests: XCTestCase {
    func test四種長相四個人四張不同的圖() {
        let walks = (0 ..< 4).map { PixelArt.folk($0, pose: .walk, looks: 4).rows }
        XCTAssertEqual(Set(walks).count, 4)
        XCTAssertEqual(PixelArt.folk(2, pose: .walk, looks: 4), PixelArtFolk.smith)
        XCTAssertEqual(PixelArt.folk(3, pose: .walk, looks: 4), PixelArtFolk.scholar)
        // 第五個人輪回第一種
        XCTAssertEqual(PixelArt.folk(4, pose: .walk, looks: 4), PixelArtSpirits.villager)
    }

    func test長相只有兩種時跟以前一樣雙數村民單數農夫() {
        XCTAssertEqual(PixelArt.folk(0, pose: .walk), PixelArtSpirits.villager)
        XCTAssertEqual(PixelArt.folk(1, pose: .walk), PixelArtSpirits.farmer)
        XCTAssertEqual(PixelArt.folk(2, pose: .raise), PixelArtPoses.villagerRaise)
        XCTAssertEqual(PixelArt.folk(3, pose: .bow), PixelArtPoses.farmerBow)
        XCTAssertEqual(PixelArt.folk(3, pose: .walk, looks: 2), PixelArtSpirits.farmer)
    }

    func test長相的種數夾在一到四() {
        for index in 0 ..< 8 {
            XCTAssertEqual(PixelArt.folk(index, pose: .walk, looks: 1), PixelArtSpirits.villager)
            XCTAssertEqual(PixelArt.folk(index, pose: .walk, looks: 0), PixelArtSpirits.villager)
            XCTAssertEqual(
                PixelArt.folk(index, pose: .walk, looks: 9),
                PixelArt.folk(index, pose: .walk, looks: 4)
            )
        }
        XCTAssertEqual(PixelArt.folk(-1, pose: .walk, looks: 4), PixelArtFolk.scholar)
    }

    func test每個時代有幾種長相() {
        XCTAssertEqual(TribeEra.allCases.map(PixelArt.folkLooks), [1, 2, 2, 4, 4])
    }

    func test走路兩格只換腳() {
        for index in 0 ..< 4 {
            let walk = PixelArt.folk(index, pose: .walk, looks: 4)
            let step = PixelArt.folk(index, pose: .walk, step: true, looks: 4)
            XCTAssertNotEqual(walk, step, "\(index)")
            XCTAssertEqual(walk.width, step.width, "\(index)")
            XCTAssertEqual(walk.height, step.height, "\(index)")
            // 頭與身體不動：腳以上每一列都一樣
            XCTAssertEqual(walk.rows.dropLast(2), step.rows.dropLast(2), "\(index)")
        }
    }

    func test舉手十二高彎腰七高寬都是八而且腳不跳() {
        for index in 0 ..< 4 {
            let stand = PixelArt.folk(index, pose: .walk, looks: 4)
            let raise = PixelArt.folk(index, pose: .raise, looks: 4)
            let bow = PixelArt.folk(index, pose: .bow, looks: 4)
            XCTAssertEqual([stand.width, raise.width, bow.width], [8, 8, 8], "\(index)")
            XCTAssertEqual([stand.height, raise.height, bow.height], [10, 12, 7], "\(index)")
            // 腳那兩列不變，換姿勢時腳才不會跳
            XCTAssertEqual(raise.rows.suffix(2), stand.rows.suffix(2), "\(index)")
            XCTAssertEqual(bow.rows.suffix(2), stand.rows.suffix(2), "\(index)")
            // 舉手、彎腰不看 step
            XCTAssertEqual(PixelArt.folk(index, pose: .raise, step: true, looks: 4), raise)
            XCTAssertEqual(PixelArt.folk(index, pose: .bow, step: true, looks: 4), bow)
        }
    }
}
