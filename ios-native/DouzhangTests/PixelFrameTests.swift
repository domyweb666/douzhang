@testable import Douzhang
import XCTest

/// 像素框的座標：十二個頂點、太小的長方形、凸起與按下去各在哪、寬高對到螢幕像素。
final class PixelFrameTests: XCTestCase {
    func test十二個頂點是四個角各切掉一格() {
        let rect = CGRect(x: 10, y: 20, width: 60, height: 30)
        let points = PixelFrameMath.corners(in: rect, unit: 3)
        let expected = [
            CGPoint(x: 13, y: 20), CGPoint(x: 67, y: 20), CGPoint(x: 67, y: 23),
            CGPoint(x: 70, y: 23), CGPoint(x: 70, y: 47), CGPoint(x: 67, y: 47),
            CGPoint(x: 67, y: 50), CGPoint(x: 13, y: 50), CGPoint(x: 13, y: 47),
            CGPoint(x: 10, y: 47), CGPoint(x: 10, y: 23), CGPoint(x: 13, y: 23),
        ]
        XCTAssertEqual(points, expected)
        // 四個角落本身被切掉了
        let outer = [
            CGPoint(x: 10, y: 20), CGPoint(x: 70, y: 20),
            CGPoint(x: 70, y: 50), CGPoint(x: 10, y: 50),
        ]
        for corner in outer {
            XCTAssertFalse(points.contains(corner), "\(corner)")
        }
    }

    func test比兩格還小的長方形缺口跟著縮點不會跑到外面() {
        let small = CGRect(x: 5, y: 5, width: 4, height: 2)
        let points = PixelFrameMath.corners(in: small, unit: 3)
        XCTAssertEqual(points.count, 12)
        for point in points {
            XCTAssertGreaterThanOrEqual(point.x, small.minX, "\(point)")
            XCTAssertLessThanOrEqual(point.x, small.maxX, "\(point)")
            XCTAssertGreaterThanOrEqual(point.y, small.minY, "\(point)")
            XCTAssertLessThanOrEqual(point.y, small.maxY, "\(point)")
        }
        // 高只有 2：缺口縮成 1，上下兩條邊各自還有長度（左端在右端的左邊）
        XCTAssertEqual(points[0], CGPoint(x: 6, y: 5))
        XCTAssertEqual(points[1], CGPoint(x: 8, y: 5))
        // 線寬給負的當成沒有缺口
        let flat = PixelFrameMath.corners(in: small, unit: -3)
        XCTAssertEqual(flat.first, CGPoint(x: 5, y: 5))
    }

    func test空的長方形回空的() {
        XCTAssertEqual(PixelFrameMath.corners(in: .zero, unit: 3), [])
        XCTAssertEqual(PixelFrameMath.corners(in: .null, unit: 3), [])
        let line = CGRect(x: 0, y: 0, width: 40, height: 0)
        XCTAssertEqual(PixelFrameMath.corners(in: line, unit: 3), [])
        // 往內縮過頭（strokeBorder 會遇到）也一樣
        let gone = CGRect(x: 0, y: 0, width: 4, height: 4).insetBy(dx: 3, dy: 3)
        XCTAssertEqual(PixelFrameMath.corners(in: gone, unit: 3), [])
    }

    func test凸起在下面按下去整顆往下移凸起收掉() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 71)
        let raised = PixelFrameMath.parts(in: rect, unit: 3, depth: 5, sunk: false)
        XCTAssertEqual(raised.block, CGRect(x: 0, y: 0, width: 100, height: 66))
        XCTAssertEqual(raised.face, CGRect(x: 3, y: 3, width: 94, height: 60))
        XCTAssertEqual(raised.foot, CGRect(x: 3, y: 66, width: 94, height: 5))
        XCTAssertEqual(raised.glint, CGRect(x: 3, y: 3, width: 94, height: 3))

        let sunk = PixelFrameMath.parts(in: rect, unit: 3, depth: 5, sunk: true)
        XCTAssertEqual(sunk.block, CGRect(x: 0, y: 5, width: 100, height: 66))
        XCTAssertEqual(sunk.face, CGRect(x: 3, y: 8, width: 94, height: 60))
        XCTAssertEqual(sunk.foot.height, 0)
        // 按下去那塊底的大小不變，只是往下移了凸起那麼多
        XCTAssertEqual(sunk.face.size, raised.face.size)
        XCTAssertEqual(sunk.face.minY - raised.face.minY, 5)
        XCTAssertEqual(sunk.block.maxY, rect.maxY)
    }

    func test沒有凸起時整塊都是框() {
        let rect = CGRect(x: 4, y: 8, width: 48, height: 26)
        let flat = PixelFrameMath.parts(in: rect, unit: 2, depth: 0, sunk: false)
        XCTAssertEqual(flat.block, rect)
        XCTAssertEqual(flat.face, CGRect(x: 6, y: 10, width: 44, height: 22))
        XCTAssertEqual(flat.foot.height, 0)
        XCTAssertEqual(PixelFrameMath.parts(in: rect, unit: 2, depth: 0, sunk: true), flat)
    }

    func test位子太小不會算出負的寬高() {
        let tiny = CGRect(x: 0, y: 0, width: 4, height: 3)
        for sunk in [false, true] {
            let parts = PixelFrameMath.parts(in: tiny, unit: 3, depth: 5, sunk: sunk)
            for piece in [parts.block, parts.face, parts.foot, parts.glint] {
                XCTAssertGreaterThanOrEqual(piece.width, 0, "\(piece)")
                XCTAssertGreaterThanOrEqual(piece.height, 0, "\(piece)")
                XCTAssertGreaterThanOrEqual(piece.minY, tiny.minY, "\(piece)")
                XCTAssertLessThanOrEqual(piece.maxY, tiny.maxY, "\(piece)")
            }
        }
    }

    func test寬高對到整數個螢幕像素左上角不動() {
        let rect = CGRect(x: 16, y: 7, width: 110.4, height: 71.2)
        let triple = PixelFrameMath.snapped(rect, scale: 3)
        XCTAssertEqual(triple.origin, rect.origin)
        XCTAssertEqual(triple.width, 331.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(triple.height, 214.0 / 3, accuracy: 0.0001)
        // 除不盡的三分之一點（三顆一樣寬）本來就在像素上，不能被吃掉一個像素
        let third = CGRect(x: 0, y: 0, width: 331.0 / 3, height: 60)
        XCTAssertEqual(PixelFrameMath.snapped(third, scale: 3).width, 331.0 / 3, accuracy: 0.0001)
        let double = PixelFrameMath.snapped(rect, scale: 2)
        XCTAssertEqual(double.width, 110.5, accuracy: 0.0001)
        XCTAssertEqual(double.height, 71, accuracy: 0.0001)
        // 倍率壞掉就原樣還回去
        XCTAssertEqual(PixelFrameMath.snapped(rect, scale: 0), rect)
    }
}
