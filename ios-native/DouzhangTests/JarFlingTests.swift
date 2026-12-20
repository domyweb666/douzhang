@testable import Douzhang
import XCTest

/// 鈴響頁把番茄拖下去放開、接著就回待機：那顆不掛藤，從放手的地方掉進番茄堆。
@MainActor
final class JarFlingTests: XCTestCase {
    private let one = [JarBean(len: 25, color: .red)]

    /// 每條測試放進去的那顆都會被拿走（過期的也清掉），不會留給別的測試。
    private func toss(x: Double = 120, y: Double = 300, heldAt: TimeInterval) -> Toss {
        Toss(x: x, y: y, size: 56, speed: 600, tint: TagTint(color: .red), heldAt: heldAt)
    }

    private func mounted() -> JarScene {
        let scene = JarScene()
        scene.layout(width: 393, height: 852, beans: one, seen: 0)
        return scene
    }

    func test放手的那顆不掛藤從放手的地方往下掉() throws {
        FeelCues.shared.hold(toss(heldAt: ProcessInfo.processInfo.systemUptime))
        let scene = mounted()
        JarLab.play(scene, seconds: JarTuning.tick)
        XCTAssertTrue(scene.vines.isEmpty)
        let body = try XCTUnwrap(scene.world.bodies.first)
        XCTAssertTrue(body.fresh)
        XCTAssertEqual(body.x, 120, accuracy: 1)
        XCTAssertGreaterThanOrEqual(body.y, 300)
        XCTAssertLessThan(body.y, 320)
        XCTAssertGreaterThan(body.velY, 0)
        JarLab.play(scene, seconds: 4)
        let landed = try XCTUnwrap(scene.world.bodies.first)
        XCTAssertFalse(landed.fresh)
        XCTAssertEqual(landed.y, 852 - landed.radius, accuracy: 1)
    }

    func test放手太久才輪到番茄堆就照常掛藤() {
        let longAgo = ProcessInfo.processInfo.systemUptime - Tokens.Heft.tossFresh - 1
        FeelCues.shared.hold(toss(heldAt: longAgo))
        let scene = mounted()
        JarLab.play(scene, seconds: 0.1)
        XCTAssertTrue(scene.world.bodies.isEmpty)
        XCTAssertEqual(scene.vines.holding.count, 1)
    }

    func test只拿得到一次() {
        FeelCues.shared.hold(toss(heldAt: 100))
        XCTAssertNotNil(FeelCues.shared.take(now: 100.5))
        XCTAssertNil(FeelCues.shared.take(now: 100.5))
    }

    func test放手的地方太靠邊或太低就夾回番茄堆裡() throws {
        let scene = mounted()
        JarLab.play(scene, seconds: 0.1)
        scene.fling(toss(x: -40, y: 5000, heldAt: 0), bean: one[0], radius: 28)
        let body = try XCTUnwrap(scene.world.bodies.last)
        XCTAssertEqual(body.x, 28)
        XCTAssertEqual(body.y, 852 - 28)
    }
}
