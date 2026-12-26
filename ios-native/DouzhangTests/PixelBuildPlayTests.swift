@testable import Douzhang
import XCTest

private let art = Tokens.Layers.self

/// 正在蓋的那一塊地：還沒開始是原本的樣子、疊完是真的狀態、灰與光點、什麼時候敲與拜。
final class PixelBuildPlayTests: XCTestCase {
    private func play(from: Int = 0, into: Int? = nil, wasEmpty: Bool = true) -> PixelBuildPlay {
        PixelBuildPlay(
            plot: 3,
            wide: 14,
            layers: PixelLayers(tall: 16, from: from, into: into),
            start: 1000,
            wasEmpty: wasEmpty
        )
    }

    /// 這一格畫了圖的哪幾列、各畫在第幾列
    private func drawn(_ frame: PixelLayersFrame) -> [Int] {
        (0 ..< 16).compactMap { frame.settled($0, tall: 16) }
    }

    func test時間軸的時刻還是舊的畫送之前的樣子不先閃一格蓋好的() {
        let empty = play()
        let site = play(from: 6, into: 9, wasEmpty: false)
        for time in [0.0, 500, 999.7] {
            XCTAssertTrue(empty.showsMark(at: empty.past(time)))
            XCTAssertFalse(empty.showsGhost(at: empty.past(time)))
            XCTAssertFalse(site.showsMark(at: site.past(time)))
            XCTAssertTrue(site.showsGhost(at: site.past(time)))
            XCTAssertEqual(site.layers.frame(at: site.past(time)).rows, 6)
        }
        XCTAssertEqual(empty.past(.nan), 0)
        var held = empty
        held.hold = 0.8
        XCTAssertEqual(held.past(5), 0.8)
    }

    func test疊完停下來的那一格就是真的狀態() {
        let whole = play()
        let last = whole.layers.frame(at: whole.settles)
        XCTAssertEqual(last, PixelLayersFrame(rows: 16))
        XCTAssertEqual(drawn(last), Array(0 ..< 16))
        XCTAssertFalse(whole.showsGhost(at: whole.settles))
        let part = play(into: 5)
        XCTAssertEqual(part.layers.frame(at: part.settles), PixelLayersFrame(rows: 5))
        XCTAssertTrue(part.showsGhost(at: part.settles))
        XCTAssertEqual(drawn(PixelLayersFrame(rows: 5)), Array(11 ..< 16))
    }

    func test壓扁抽掉中間一列離地那層往上一格不空一條() {
        let flat = drawn(PixelLayersFrame(rows: 16, squash: 1))
        XCTAssertEqual(flat, Array(1 ..< 16))
        let air = PixelLayersFrame(rows: 5, fresh: 3)
        let high = (0 ..< 16).compactMap { air.falling($0, tall: 16) }
        XCTAssertEqual(drawn(air).min(), 11)
        XCTAssertEqual(high, [7, 8, 9, 10])
        let still = PixelLayersFrame(rows: 5)
        XCTAssertTrue((0 ..< 16).allSatisfy { still.falling($0, tall: 16) == nil })
    }

    func test一秒畫三十次每一層都畫得到離地那一格不左右晃() {
        let layers = PixelLayers(tall: 16)
        for shift in stride(from: 0.0, to: art.beat, by: 0.003) {
            let times = stride(from: shift, to: layers.done, by: art.beat)
            let frames = times.map { layers.frame(at: $0) }
            let airs = frames.filter { $0.fresh > 0 }
            XCTAssertGreaterThanOrEqual(airs.count, art.steps)
            XCTAssertTrue(frames.allSatisfy { $0.sway == 0 })
        }
    }

    func test房子架子加號整段都在那一小張裡面不會被切掉() {
        let field = Tokens.TribeArt.self
        for wide in [5, 14, 19, 22] {
            for tall in [1, 6, 16, 20] {
                let play = PixelBuildPlay(
                    plot: 3,
                    wide: wide,
                    layers: PixelLayers(tall: tall),
                    start: 0,
                    wasEmpty: true
                )
                let room = play.room
                let inset = (field.plotWide - wide) / 2
                // 圖的左右各一格架子
                XCTAssertLessThanOrEqual(room.left, inset - 1)
                XCTAssertGreaterThanOrEqual(room.left + room.cols, inset + wide + 1)
                // 整塊地都在：「＋」在正中間
                XCTAssertLessThanOrEqual(room.left, 0)
                XCTAssertGreaterThanOrEqual(room.left + room.cols, field.plotWide)
                XCTAssertGreaterThan(room.tall, field.markLift + field.markArm / 2)
                for past in KneelSample.ticks(to: play.ends) {
                    XCTAssertLessThanOrEqual(highest(play, at: past), room.tall, "\(past)")
                }
            }
        }
    }

    /// 這一格畫到離腳幾格高：架子、放穩的、離地的那一層取最高的
    private func highest(_ play: PixelBuildPlay, at past: Double) -> Int {
        let tall = play.layers.tall
        let frame = play.layers.frame(at: past)
        let still = (0 ..< tall).compactMap { frame.settled($0, tall: tall) }
        let air = (0 ..< tall).compactMap { frame.falling($0, tall: tall) }
        let top = min(still.min() ?? tall, air.min() ?? tall)
        return max(frame.posts, tall - top)
    }

    func test灰在那一層的高度揚起來蓋好才有光點() {
        let whole = play()
        XCTAssertTrue(whole.dust(at: -1).isEmpty)
        XCTAssertTrue(whole.dust(at: 0.1).isEmpty)
        XCTAssertEqual(whole.dust(at: whole.layers.knock(0) + 0.05).count, art.dustFew)
        let late = whole.dust(at: whole.layers.knock(5) + 0.01).map(\.row).min() ?? 0
        XCTAssertLessThan(late, -10)
        XCTAssertGreaterThanOrEqual(whole.dust(at: whole.layers.done).count, art.dustMany)
        XCTAssertEqual(whole.sparks(at: whole.layers.done + 0.1).count, art.sparks)
        XCTAssertTrue(whole.sparks(at: whole.layers.done - 0.01).isEmpty)
        XCTAssertTrue(whole.sparks(at: whole.ends).isEmpty)
        XCTAssertTrue(whole.dust(at: whole.ends).isEmpty)
        let part = play(into: 5)
        XCTAssertTrue(part.sparks(at: part.layers.done + 0.1).isEmpty)
        XCTAssertTrue(part.dust(at: part.ends).isEmpty)
    }

    func test每一層敲一下疊完才拜照先後排() {
        for play in [play(), play(into: 5), play(from: 6, into: 9, wasEmpty: false)] {
            let beats = PixelBuildBeat.list(play)
            XCTAssertEqual(beats.map(\.time), beats.map(\.time).sorted())
            XCTAssertEqual(beats.count, play.layers.steps + 3)
            XCTAssertEqual(beats.first?.kind, .knock(0))
            XCTAssertEqual(beats.suffix(3).map(\.kind), [.done, .settled, .end])
        }
    }

    func test三張定格各在對的那一刻() {
        let layers = PixelLayers(tall: 16)
        let stack = layers.frame(at: PixelBuildMoment.stack.past(in: layers))
        XCTAssertGreaterThan(stack.fresh, 0)
        XCTAssertGreaterThan(stack.rows, 0)
        XCTAssertTrue(layers.frame(at: PixelBuildMoment.flash.past(in: layers)).isFlash)
        XCTAssertEqual(PixelLayers.cheer(0, at: PixelBuildMoment.hopPast), 2)
    }
}
