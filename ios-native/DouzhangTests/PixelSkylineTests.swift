@testable import Douzhang
import XCTest

/// 首頁的地平線要替佈景（樹、城門）讓位，太陽與雲要讓開大時間（介面改版 DD2 看截圖修的）。
final class PixelSkylineTests: XCTestCase {
    func test佈景碰不到字時地面不變() {
        // iPhone 402 寬：場景高 728、地面原本 347、天空那一塊下緣 337，農耕的樹高出 13 格
        let sky = CGRect(x: 0, y: 74, width: 402, height: 263)
        let line = HomeSkyline.horizon(sky: sky, height: 728, ground: 347, rise: 13)
        XCTAssertEqual(line, 728 - 347)
    }

    func test佈景的頂不壓到最下面那行字() {
        // 大字級（下緣 419）、六種物資（下緣 373）、小手機（下緣 295、場景高 557）
        let cases: [(bottom: CGFloat, height: CGFloat)] = [(419, 728), (373, 728), (295, 557)]
        for era in TribeEra.allCases {
            let rise = PixelArtScenery.decor(era).rise
            XCTAssertGreaterThan(rise, 0, "\(era)")
            for item in cases {
                let sky = CGRect(x: 0, y: 0, width: 402, height: item.bottom)
                let line = HomeSkyline.horizon(
                    sky: sky,
                    height: item.height,
                    ground: 312,
                    rise: rise
                )
                let cell = (item.height - line) / CGFloat(Tokens.TribeArt.fieldRows)
                let top = line - CGFloat(rise) * cell
                let words = item.bottom - Tokens.PixelHome.lineSlack
                XCTAssertGreaterThanOrEqual(top, words - 0.001, "\(era) \(item.bottom)")
            }
        }
    }

    func test太陽與雲跟大時間同一排() {
        // 換什麼那一行（一個點擊框加間距）的上面，再高 sunDrop
        let sky = CGRect(x: 0, y: 74, width: 402, height: 263)
        let foot = HomeSkyline.clockFoot(sky: sky)
        let clock = sky.maxY - Tokens.Shape.tapMin - Tokens.PixelHome.clockGap
        XCTAssertEqual(foot, clock - Tokens.PixelHome.sunDrop)
        // 多了「下一樣」那一顆：天空那一塊跟著長高，太陽與雲留在大時間那一排
        let taller = CGRect(x: 0, y: 74, width: 402, height: 263 + 52)
        XCTAssertEqual(HomeSkyline.clockFoot(sky: taller, goal: 52), foot)
    }

    func test祭典的鳥與風箏讓開大時間() {
        // 402 寬、一格 10 像素是 120 格；大時間從第 28 格開始，計時中的弧線在最左邊 11 格
        let room = PixelShowRoom(cols: 120, sky: 114, ground: 104)
        let home = Tokens.PixelHome.self
        for era in TribeEra.allCases {
            let lift = PixelArtScenery.decor(era).rise + home.birdGap
            for tick in 0 ..< 60 {
                let birds = PixelShow.birds(tick: tick, room: room, lift: lift)
                // 換什麼那一行的下緣在佈景的頂上面兩格左右：鳥不會飛到字的高度
                XCTAssertTrue(birds.allSatisfy { $0.row >= -lift - 1 }, "\(era)")
                for share in [home.kiteShareIdle, home.kiteShareFocus] {
                    let kite = PixelShow.kite(
                        tick: tick,
                        room: room,
                        share: share,
                        lift: home.kiteLift
                    )
                    XCTAssertTrue(kite.allSatisfy { $0.col + $0.wide <= 28 })
                }
            }
        }
    }
}
