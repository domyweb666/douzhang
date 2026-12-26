@testable import Douzhang
import XCTest

private let art = Tokens.Layers.self

/// 蓋房子一層層疊上去的時間表。
final class PixelLayersTests: XCTestCase {
    func test從空地蓋整棟六層節奏跟原型一樣() {
        let plan = PixelLayers(tall: 16)
        XCTAssertEqual(plan.steps, art.steps)
        XCTAssertEqual(plan.raised, 1.35, accuracy: 1e-9)
        XCTAssertEqual(plan.done, 1.62, accuracy: 1e-9)
        XCTAssertEqual(plan.knock(5), art.blinkTime + art.stepTime * 5)
        XCTAssertTrue(plan.isWhole)
    }

    func test只會往上疊最後剛好整棟() {
        for tall in [1, 5, 9, 12, 16, 20] {
            for from in [0, tall / 2] {
                let plan = PixelLayers(tall: tall, from: from)
                var before = from
                for past in KneelSample.ticks(to: plan.done + 0.5) {
                    let frame = plan.frame(at: past)
                    let shown = frame.rows + frame.fresh
                    XCTAssertGreaterThanOrEqual(shown, before, "\(tall) \(past)")
                    XCTAssertLessThanOrEqual(shown, tall)
                    XCTAssertLessThanOrEqual(frame.posts, tall + art.postOver)
                    before = shown
                }
                XCTAssertEqual(plan.frame(at: plan.done + 1), PixelLayersFrame(rows: tall))
            }
        }
    }

    func test蓋好那一下壓一格閃一下架子已經收掉() {
        let plan = PixelLayers(tall: 16)
        XCTAssertGreaterThan(plan.frame(at: 0.8).posts, 0)
        XCTAssertTrue(plan.frame(at: 0.8).hasBar)
        let done = plan.frame(at: plan.done)
        XCTAssertEqual(done, PixelLayersFrame(rows: 16, squash: 1, isFlash: true))
        XCTAssertFalse(plan.frame(at: 1.5).hasBar)
    }

    func test只送一部分層數少疊完不閃不壓() {
        let plan = PixelLayers(tall: 18, from: 6, into: 9)
        XCTAssertEqual(plan.steps, 1)
        XCTAssertFalse(plan.isWhole)
        XCTAssertEqual(plan.frame(at: 0.1), PixelLayersFrame(rows: 6))
        XCTAssertEqual(plan.frame(at: plan.done), PixelLayersFrame(rows: 9))
        XCTAssertLessThan(plan.done, PixelLayers(tall: 18).done)
    }

    func test壞掉的數字有定義() {
        XCTAssertEqual(PixelLayers(tall: -3).frame(at: 1).rows, 0)
        XCTAssertEqual(PixelLayers(tall: 10, from: 20, into: 5).from, 5)
        XCTAssertEqual(PixelLayers(tall: 10).frame(at: .nan), PixelLayersFrame())
        XCTAssertEqual(PixelLayers(tall: 10).frame(at: -1), PixelLayersFrame())
    }

    func test蓋好之後輪流跳不是一起跳() {
        XCTAssertNil(PixelLayers.cheer(1, at: 0))
        XCTAssertEqual(PixelLayers.cheer(0, at: 0), 0)
        XCTAssertNil(PixelLayers.cheer(0, at: art.cheerTime))
        XCTAssertEqual(PixelLayers.cheer(0, at: art.cheerLap / 4), 2)
        XCTAssertEqual(PixelLayers.cheerEnds(0), 0)
    }
}
