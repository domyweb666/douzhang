@testable import Douzhang
import XCTest

/// 整頁部落場景的格子換算：24 塊地排在哪、點下去是哪一塊、小手機與高地面怎麼辦。
final class PixelFieldTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    /// 用螢幕像素講：整幅多寬多高、地面多高、螢幕一點幾個像素
    private func makeGrid(
        widthPx: Int,
        heightPx: Int,
        groundPx: Int,
        scale: CGFloat
    ) -> PixelFieldGrid {
        PixelFieldGrid(
            size: CGSize(width: CGFloat(widthPx) / scale, height: CGFloat(heightPx) / scale),
            horizonY: CGFloat(heightPx - groundPx) / scale,
            displayScale: scale
        )
    }

    /// 一般手機那麼大：1179×2622 像素、一點三個像素，地面給得剛剛好（936 像素）
    private func phoneGrid() -> PixelFieldGrid {
        makeGrid(widthPx: 1179, heightPx: 2622, groundPx: 936, scale: 3)
    }

    private func allFrames(_ field: PixelFieldGrid) -> [CGRect] {
        (0 ..< TribeRule.plotCount).map { field.frame(of: $0) }
    }

    func test手機上一格九個像素二十四塊地不重疊都在地面裡() {
        let field = phoneGrid()
        XCTAssertEqual(field.unit, 9)
        XCTAssertEqual(field.cols, 131)
        let frames = allFrames(field)
        XCTAssertEqual(frames.count, 24)
        let whole = CGRect(x: 0, y: 0, width: 393, height: 874)
        let horizonY: CGFloat = 562
        for (index, frame) in frames.enumerated() {
            XCTAssertTrue(whole.contains(frame), "\(index)")
            XCTAssertGreaterThanOrEqual(frame.minY, horizonY, "\(index)")
            XCTAssertEqual(frame.width, CGFloat(art.plotWide * 9) / 3, accuracy: 0.001)
            XCTAssertEqual(frame.height, CGFloat(art.plotTall * 9) / 3, accuracy: 0.001)
            for other in frames.dropFirst(index + 1) {
                // 相鄰的兩塊邊貼著邊：交集是一條線，面積是 0
                let overlap = frame.intersection(other)
                let area = overlap.isNull ? 0 : overlap.width * overlap.height
                XCTAssertEqual(area, 0, accuracy: 0.001, "\(index)")
            }
        }
        // 六欄置中：左右留的空差不到兩格
        let left = frames[0].minX
        let right = whole.maxX - frames[5].maxX
        XCTAssertEqual(left, right, accuracy: CGFloat(9 * 2) / 3)
    }

    func test每塊地的中心點回去是自己天空與格子外不是() {
        let field = phoneGrid()
        let frames = allFrames(field)
        for (index, frame) in frames.enumerated() {
            XCTAssertEqual(field.plot(at: CGPoint(x: frame.midX, y: frame.midY)), index)
            XCTAssertEqual(field.plot(at: CGPoint(x: frame.minX + 1, y: frame.minY + 1)), index)
        }
        // 天空、地平線到第一排中間、左右留的空、最前面村民那一排、畫面外、壞掉的數字
        XCTAssertNil(field.plot(at: CGPoint(x: 200, y: 100)))
        XCTAssertNil(field.plot(at: CGPoint(x: 200, y: 564)))
        XCTAssertNil(field.plot(at: CGPoint(x: frames[0].minX - 2, y: frames[0].midY)))
        XCTAssertNil(field.plot(at: CGPoint(x: frames[5].maxX + 2, y: frames[5].midY)))
        XCTAssertNil(field.plot(at: CGPoint(x: 200, y: frames[23].maxY + 2)))
        XCTAssertNil(field.plot(at: CGPoint(x: -50, y: -50)))
        XCTAssertNil(field.plot(at: CGPoint(x: CGFloat.nan, y: 600)))
    }

    func test小手機地面不夠高格子變小還是都在地面裡() {
        let field = makeGrid(widthPx: 750, heightPx: 1334, groundPx: 424, scale: 2)
        XCTAssertEqual(field.unit, 4)
        let horizonY = CGFloat(1334 - 424) / 2
        let whole = CGRect(x: 0, y: 0, width: 375, height: 667)
        for (index, frame) in allFrames(field).enumerated() {
            XCTAssertTrue(whole.contains(frame), "\(index)")
            XCTAssertGreaterThanOrEqual(frame.minY, horizonY, "\(index)")
            XCTAssertEqual(field.plot(at: CGPoint(x: frame.midX, y: frame.midY)), index)
        }
    }

    func test地面比原本高格子貼著底邊第一排離地平線變遠() {
        let snug = phoneGrid()
        let roomy = makeGrid(widthPx: 1179, heightPx: 2622, groundPx: 1500, scale: 3)
        XCTAssertEqual(roomy.unit, snug.unit)
        // 離底邊一樣遠
        XCTAssertEqual(roomy.frame(of: 0), snug.frame(of: 0))
        XCTAssertEqual(roomy.frame(of: 23), snug.frame(of: 23))
        let frontRows = art.fieldRows - art.plotTop - 3 * art.plotTall
        XCTAssertEqual(roomy.foot(row: 3), 2622 - frontRows * 9)
        // 離地平線變遠
        let snugGap = snug.foot(row: 0) - snug.horizonPx
        let roomyGap = roomy.foot(row: 0) - roomy.horizonPx
        XCTAssertEqual(snugGap, art.plotTop * 9)
        XCTAssertEqual(roomyGap - snugGap, 1500 - 936)
    }

    func test大小是零或壞掉的數字不當掉() {
        let empty = PixelFieldGrid(size: .zero, horizonY: 0, displayScale: 3)
        XCTAssertEqual(empty.unit, 1)
        XCTAssertEqual(empty.cols, 0)
        XCTAssertNil(empty.plot(at: CGPoint(x: 10, y: 10)))
        XCTAssertEqual(allFrames(empty).count, 24)
        let broken = PixelFieldGrid(
            size: CGSize(width: CGFloat.infinity, height: CGFloat.nan),
            horizonY: -CGFloat.infinity,
            displayScale: 0
        )
        XCTAssertEqual(broken.unit, 1)
        XCTAssertEqual(broken.heightPx, 0)
        XCTAssertEqual(broken.scale, 1)
        XCTAssertEqual(allFrames(broken).count, 24)
        // 地平線比整幅還低：當成沒有地面
        let sunk = PixelFieldGrid(
            size: CGSize(width: 393, height: 200),
            horizonY: 900,
            displayScale: 3
        )
        XCTAssertEqual(sunk.horizonPx, 600)
        XCTAssertEqual(sunk.unit, 1)
    }

    func test這麼寬的場景地面原本多高() {
        let phone = PixelFieldLayout.naturalGround(width: 393, displayScale: 3)
        let small = PixelFieldLayout.naturalGround(width: 375, displayScale: 2)
        let none = PixelFieldLayout.naturalGround(width: 0, displayScale: 3)
        XCTAssertEqual(phone, 312, accuracy: 0.001)
        XCTAssertEqual(small, 312, accuracy: 0.001)
        XCTAssertEqual(none, CGFloat(art.fieldRows) / 3, accuracy: 0.001)
        // 給這麼高的地面，格子剛好用到寬能給的最大那一格
        let field = PixelFieldGrid(
            size: CGSize(width: 393, height: 874),
            horizonY: 874 - phone,
            displayScale: 3
        )
        XCTAssertEqual(field.unit, 9)
    }

    func test站在那塊地正下方換成橫的幾成再換回來() {
        let field = phoneGrid()
        let width = PixelArtSpirits.villager.width
        for plot in [0, 5, 8, 23] {
            let share = field.share(under: plot, width: width)
            XCTAssertGreaterThanOrEqual(share, 0)
            XCTAssertLessThanOrEqual(share, 1)
            let col = field.col(share, width: width)
            let middle = CGFloat(col * field.unit + width * field.unit / 2) / 3
            XCTAssertEqual(middle, field.frame(of: plot).midX, accuracy: CGFloat(field.unit) / 3)
        }
        XCTAssertEqual(field.col(0, width: width), 0)
        XCTAssertEqual(field.col(1, width: width), field.cols - width)
        XCTAssertEqual(field.col(.nan, width: width), 0)
        XCTAssertEqual(field.col(9, width: width), field.cols - width)
    }
}
