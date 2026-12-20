@testable import Douzhang
import XCTest

/// 咕咚那一下：剛落地的那顆把旁邊躺著的擠開。
final class JarSqueezeTests: XCTestCase {
    /// 中間一顆剛落地的，左右各一顆貼著它躺在底上，遠處再一顆。
    private func pile() -> JarWorld {
        var world = JarLab.world()
        world.addBody(JarLab.body(28, 150, 372))
        world.addBody(JarLab.body(28, 100, 372))
        world.addBody(JarLab.body(28, 200, 372))
        world.addBody(JarLab.body(28, 280, 372))
        return world
    }

    func test旁邊的往外推遠的不動自己也不動() {
        var world = pile()
        let landed = world.bodies[0].id
        world.squeeze(around: [landed], reach: 1.6, speed: 170)
        XCTAssertEqual(world.bodies[0].velX, 0)
        XCTAssertLessThan(world.bodies[1].velX, 0)
        XCTAssertGreaterThan(world.bodies[2].velX, 0)
        XCTAssertEqual(world.bodies[1].velX, -world.bodies[2].velX, accuracy: 1e-9)
        XCTAssertEqual(world.bodies[3].velX, 0)
    }

    func test只給速度不搬位置而且不超過最快() {
        var world = pile()
        let before = world.bodies.map(\.x)
        world.squeeze(around: [world.bodies[0].id], reach: 1.6, speed: 170)
        XCTAssertEqual(world.bodies.map(\.x), before)
        for body in world.bodies {
            XCTAssertLessThanOrEqual(hypot(body.velX, body.velY), 170)
        }
    }

    func test越近推得越快() {
        var world = JarLab.world()
        world.addBody(JarLab.body(28, 150, 372))
        world.addBody(JarLab.body(28, 110, 372))
        world.addBody(JarLab.body(28, 220, 372))
        world.squeeze(around: [world.bodies[0].id], reach: 1.6, speed: 170)
        XCTAssertGreaterThan(abs(world.bodies[1].velX), abs(world.bodies[2].velX))
    }

    func test在它下面的不往下推在上面的往上推() {
        var world = JarLab.world()
        world.addBody(JarLab.body(28, 150, 300))
        world.addBody(JarLab.body(28, 170, 350))
        world.addBody(JarLab.body(28, 130, 250))
        world.squeeze(around: [world.bodies[0].id], reach: 1.6, speed: 170)
        XCTAssertEqual(world.bodies[1].velY, 0)
        XCTAssertGreaterThan(world.bodies[1].velX, 0)
        XCTAssertLessThan(world.bodies[2].velY, 0)
    }

    func test還在掉的不推沒有這顆就什麼都不動() {
        var world = JarLab.world()
        world.addBody(JarLab.body(28, 150, 372))
        world.addBody(JarLab.body(28, 190, 340, fresh: true))
        world.squeeze(around: [world.bodies[0].id], reach: 1.6, speed: 170)
        XCTAssertEqual(world.bodies[1].velX, 0)
        world.squeeze(around: [9999], reach: 1.6, speed: 170)
        XCTAssertEqual(world.bodies.map(\.velX), [0, 0])
    }
}
