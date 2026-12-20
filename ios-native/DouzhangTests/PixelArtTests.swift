@testable import Douzhang
import XCTest

/// 遊戲層用程式畫的像素圖：每張圖的格式對、18 棟與精怪都拿得到圖、建築排得進畫面。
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
            XCTAssertNotNil(PixelWords.eraNames[era], "\(era)")
        }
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

    func test場景的格線一格是整數個像素() {
        let grid = PixelGrid(widthPx: 1074, heightPx: 603)
        XCTAssertEqual(grid.unit, 8)
        XCTAssertEqual(grid.cols, 134)
        XCTAssertEqual(grid.rows, 75)
        XCTAssertEqual(PixelGrid(widthPx: 0, heightPx: 0).cols, 0)
    }

    func test建築不管幾棟都排在兩邊留的空位中間() {
        let sizes = [(640, 360), (686, 385), (1074, 603), (1290, 725), (2048, 1150)]
        for (widthPx, heightPx) in sizes {
            let grid = PixelGrid(widthPx: widthPx, heightPx: heightPx)
            let edge = art.edgeColumns * grid.unit
            for count in 0 ... 40 {
                let plots = PixelLayout.plots(count: count, grid: grid)
                let note = "\(widthPx) 寬 \(count) 棟"
                XCTAssertLessThanOrEqual(plots.count, count, note)
                XCTAssertEqual(plots.map(\.index), Array(0 ..< plots.count), note)
                for plot in plots {
                    let side = art.spriteSide * plot.unit
                    XCTAssertGreaterThanOrEqual(plot.x, edge, note)
                    XCTAssertLessThanOrEqual(plot.x + side, grid.cols * grid.unit - edge, note)
                    XCTAssertGreaterThanOrEqual(plot.bottom - side, 0, note)
                    XCTAssertLessThanOrEqual(plot.bottom, grid.rows * grid.unit, note)
                }
            }
        }
    }

    func test六條線十八棟在手機上全部排得下而且不重疊() {
        let grid = PixelGrid(widthPx: 1074, heightPx: 603)
        let plots = PixelLayout.plots(count: 18, grid: grid)
        XCTAssertEqual(plots.count, 18)
        XCTAssertEqual(Set(plots.map(\.unit)), [6])
        XCTAssertEqual(Set(plots.map(\.bottom)).count, 3)
        for (left, right) in zip(plots, plots.dropFirst()) where left.bottom == right.bottom {
            XCTAssertGreaterThanOrEqual(right.x, left.x + art.spriteSide * left.unit)
        }
        XCTAssertEqual(PixelLayout.plots(count: 3, grid: grid).map(\.unit), [8, 8, 8])
    }

    func test小圖放在方塊正中間() {
        let spot = PixelIcon.spot(
            PixelArtNameless.longhouse,
            size: CGSize(width: 40, height: 40),
            displayScale: 3
        )
        XCTAssertEqual(spot, PixelSpot(x: 4, y: 28, unit: 7))
    }

    func test讀屏念的那句沒有的東西不念() {
        XCTAssertEqual(
            PixelWords.scene(era: .stone, buildings: 0, spirits: [], learned: []),
            "石器時代的部落"
        )
        XCTAssertEqual(
            PixelWords.scene(era: .farming, buildings: 3, spirits: [.chatter], learned: [.knocker]),
            "農耕時代的部落，3 棟建築，村裡有守門人，村子邊有嘰喳鳥"
        )
        XCTAssertEqual(
            PixelWords.scene(era: .bronze, buildings: 1, spirits: [.chatter], learned: [.chatter]),
            "青銅時代的部落，1 棟建築，村裡有念頭樹洞"
        )
    }
}
