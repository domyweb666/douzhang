@testable import Douzhang
import XCTest

private let show = Tokens.TreeShowArt.self

/// 祭典讓房子發光：燈掛在輪廓上、光只在門窗，被前面擋住的不亮；天上的讓開首頁的字與鈕。
final class PixelShowGlowTests: XCTestCase {
    private func built(_ typeId: String, tier: Int, paid: Int = 100) -> TribeBuilt {
        TribeBuilt(
            typeId: typeId,
            god: .forge,
            goods: .stone,
            tagName: "",
            color: .red,
            tier: tier,
            paid: paid,
            cost: 100,
            canGive: 0,
            laterFirst: false
        )
    }

    func test每一棟都掛得到燈而且都在自己的輪廓上() {
        for god in [TribeGod.forge, .stars] {
            for tier in 1 ... TribeRule.tiers {
                let sprite = PixelArt.building(god, tier: tier)
                let lights = PixelShow.lights(sprite)
                XCTAssertGreaterThanOrEqual(lights.bulbs.count, 3, "\(god) \(tier)")
                for bulb in lights.bulbs {
                    let rows = sprite.rows.map(Array.init)
                    let row = bulb.row + sprite.height
                    XCTAssertEqual(rows[row][bulb.col], show.bulbKey)
                    XCTAssertTrue(rows[..<row].allSatisfy { $0[bulb.col] == "." })
                }
                // 光不會多到像蓋了一塊：不到整張圖的四分之一
                XCTAssertLessThan(lights.panes.count * 4, sprite.width * sprite.height)
            }
        }
    }

    func test被前面那一排擋住的燈與光不亮() {
        let clear = [TribePlotState](repeating: .empty, count: 12)
        var plots = clear
        plots[0] = .done(built("t2", tier: 4))
        let alone = PixelShow.lights(plots, at: 0, pitch: 13)
        XCTAssertEqual(alone, PixelShow.lights(PixelArt.building(.forge, tier: 4)))
        plots[6] = .done(built("t2", tier: 5))
        let hidden = PixelShow.lights(plots, at: 0, pitch: 13)
        XCTAssertLessThan(hidden.panes.count, alone.panes.count)
        // 一排夠高的時候誰也擋不到誰
        XCTAssertEqual(PixelShow.lights(plots, at: 0, pitch: 20), alone)
        XCTAssertEqual(PixelShow.lights(clear, at: 0, pitch: 13), PixelShowLights())
    }

    func test首頁的極光在大時間那一排上面() {
        let room = PixelShowRoom(cols: 131, sky: 187, ground: 104)
        let foot = 43
        let cell: CGFloat = 3
        let lift = PixelShow.auroraLift(foot: foot, cell: cell)
        let home = Tokens.PixelHome.self
        for tick in 0 ..< 200 {
            let bands = PixelShow.aurora(tick: tick, room: room, lift: lift, sway: home.auroraSway)
            let low = bands.map { -($0.row + $0.tall) }.min() ?? 0
            XCTAssertGreaterThanOrEqual(CGFloat(low - foot) * cell, home.auroraRise)
        }
    }
}
