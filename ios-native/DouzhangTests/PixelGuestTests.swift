@testable import Douzhang
import XCTest

/// 等著的客人站在哪、點得到哪，客人留下的東西擺在哪。
final class PixelGuestTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    private struct Phone {
        var size: CGSize
        var line: CGFloat
        var scale: CGFloat
    }

    /// 131 格寬的、剛好 120 格的、一格只有兩點的小手機；排四排與六排
    private var grids: [PixelFieldGrid] {
        let phones = [
            Phone(size: CGSize(width: 393, height: 874), line: 562, scale: 3),
            Phone(size: CGSize(width: 402, height: 874), line: 520, scale: 3),
            Phone(size: CGSize(width: 375, height: 667), line: 455, scale: 2),
        ]
        return phones.flatMap { phone in
            [TribeRule.shownRowsMin, TribeRule.gridRows].map { rows in
                PixelFieldGrid(
                    size: phone.size,
                    horizonY: phone.line,
                    displayScale: phone.scale,
                    rows: rows
                )
            }
        }
    }

    // MARK: 客人

    func test客人的框點得到而且不蓋到任何一塊地() {
        for grid in grids {
            for seat in art.guestShares.indices {
                let frame = grid.guestFrame(seat)
                XCTAssertGreaterThanOrEqual(frame.width, art.touchSide)
                XCTAssertGreaterThan(frame.height, 0)
                XCTAssertGreaterThanOrEqual(frame.minX, 0)
                XCTAssertLessThanOrEqual(frame.maxX, CGFloat(grid.widthPx) / grid.scale)
                XCTAssertLessThanOrEqual(frame.maxY, CGFloat(grid.heightPx) / grid.scale + 0.01)
                // 往內縮一點點：上緣剛好貼著最後一排地的下緣，小數誤差不算蓋到
                let inner = frame.insetBy(dx: 0.01, dy: 0.01)
                for plot in 0 ..< grid.shown {
                    XCTAssertFalse(inner.intersects(grid.frame(of: plot)), "\(seat) \(plot)")
                }
                XCTAssertFalse(inner.intersects(grid.askFrame), "\(seat)")
            }
        }
    }

    func test客人站在營火右邊彼此不疊() {
        let wide = PixelArtSpirits.villager.width
        for grid in grids {
            let fire = PixelArtScenery.campfire.width
            let first = grid.guestCol(0, width: wide)
            XCTAssertGreaterThanOrEqual(first, grid.fireCol(width: fire) + fire)
            XCTAssertGreaterThanOrEqual(grid.guestCol(1, width: wide), first + wide)
        }
    }

    // MARK: 留下的東西

    func test十四樣各有一個位子() {
        let list = Array(0 ..< GuestRule.count)
        XCTAssertEqual(art.goodyMost, GuestRule.count)
        let back = PixelGoodies.back(list)
        let front = PixelGoodies.front(list)
        XCTAssertEqual(Set((back + front).map(\.who)), Set(list))
        XCTAssertEqual(back.count + front.count, list.count)
        XCTAssertEqual(Set(back.map(\.share)).count, back.count)
        XCTAssertEqual(Set(front.map(\.share)).count, front.count)
    }

    func test多一樣前面的不搬家放滿了只換最舊的() {
        let list = Array(0 ..< GuestRule.count)
        for count in 1 ..< list.count {
            let less = placed(Array(list.prefix(count)))
            let more = placed(Array(list.prefix(count + 1)))
            XCTAssertTrue(less.allSatisfy { more.contains($0) }, "\(count)")
        }
        let next = placed(list + [0])
        XCTAssertEqual(next.count, art.goodyMost)
        XCTAssertEqual(PixelGoodies.back(list + [0]).filter { $0.who == 0 }.count, 1)
    }

    private func placed(_ list: [Int]) -> [PixelGoody] {
        PixelGoodies.back(list) + PixelGoodies.front(list)
    }

    /// 哪一樣會輪到哪個位子看地圖，所以每個位子都拿最寬的來算。
    /// 120 格放八樣 16 格寬的本來就差 8 格，准相鄰的兩樣共用外框那兩格。
    func test留下的東西不出界也不疊在一起() {
        let wide = (0 ..< GuestRule.count).map { PixelArt.goody($0).width }.max() ?? 0
        XCTAssertGreaterThan(wide, 0)
        for grid in grids {
            for shares in [art.goodyBack, art.goodyFront] {
                let cols = shares.map { share in
                    grid.goodyCol(PixelGoody(who: 0, share: share, isLow: false), width: wide)
                }.sorted()
                XCTAssertGreaterThanOrEqual(cols.first ?? -1, 0)
                XCTAssertLessThanOrEqual((cols.last ?? 0) + wide, grid.cols)
                for (left, right) in zip(cols, cols.dropFirst()) {
                    XCTAssertGreaterThanOrEqual(right - left, wide - 2, "\(grid.cols)")
                }
            }
        }
    }
}
