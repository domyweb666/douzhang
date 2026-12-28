@testable import Douzhang
import XCTest

private let art = Tokens.Era.self

/// 測試共用的：原型那麼大的場景（1206×2182 個螢幕像素、地平線在 1272、橫的 150 格），與四次換時代。
enum EraSample {
    static let steps: [(from: TribeEra, into: TribeEra)] = [
        (.stone, .farming), (.farming, .bronze), (.bronze, .iron), (.iron, .city),
        (.stone, .bronze), (.farming, .iron), (.stone, .city),
    ]

    /// 原型、窄的手機、地面高（一格比較小）的寬畫面
    static let sizes: [CGSize] = [
        CGSize(width: 1206, height: 2182),
        CGSize(width: 960, height: 1500),
        CGSize(width: 2048, height: 2100),
    ]

    static func grid(_ era: TribeEra, size: CGSize = sizes[0]) -> PixelFieldGrid {
        PixelFieldGrid(
            size: size,
            horizonY: size.height * 1272 / 2182,
            displayScale: 1,
            rows: TribeRule.shownRows(era)
        )
    }

    static func cue(
        _ from: TribeEra,
        _ into: TribeEra,
        folk: Int = 4,
        start: Double = 1000,
        size: CGSize = sizes[0]
    ) -> PixelEraCue {
        let now = grid(into, size: size)
        let kneel = KneelSample.cue(folk: folk, start: start, cols: now.cols)
        return PixelEraCue(
            from: from,
            into: into,
            kneel: PixelKneelPlan(kneel),
            was: grid(from, size: size),
            now: now
        )
    }

    static func plan(_ from: TribeEra, _ into: TribeEra) throws -> PixelEraPlan {
        try XCTUnwrap(PixelEraPlan(cue(from, into)))
    }

    /// 全部的東西都問一次：壞數字不能當掉
    static func askAll(_ plan: PixelEraPlan, at past: Double) {
        _ = plan.tide(at: past)
        _ = (plan.olds + plan.news).map { plan.stand($0, at: past) }
        _ = (-1 ... 7).map { plan.row($0, at: past) }
        _ = (-1 ... 40).map { plan.patch($0, at: past) }
        _ = (-1 ... 9).map { plan.folk($0, at: past) }
        let flare = plan.flare(at: past)
        _ = PixelEraPlan.flames(flare, time: past)
        _ = PixelEraPlan.embers(flare, at: past)
        _ = (plan.shake(at: past), plan.corner(at: past))
        _ = (plan.sparks(at: past), plan.banner(at: past))
        _ = plan.dust(at: past, isSkyline: true) + plan.dust(at: past, isSkyline: false)
        _ = plan.wave.span(0, radius: plan.wave.radius(at: past))
    }
}

/// 換時代的時間表：頭尾跟平常一樣、什麼情形不演、收掉、減少動態、壞數字。
final class PixelEraPlanTests: XCTestCase {
    func test沒有往前換時代或跪拜已經收掉的不演() {
        XCTAssertNil(PixelEraPlan(EraSample.cue(.farming, .farming)))
        XCTAssertNil(PixelEraPlan(EraSample.cue(.iron, .stone)))
        var cue = EraSample.cue(.stone, .farming)
        cue.kneel.cut = 3
        XCTAssertNil(PixelEraPlan(cue))
    }

    func test第零秒是跪拜收尾那一刻演完大約六秒半以後() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            XCTAssertEqual(plan.start, 1000 + plan.cue.kneel.rises)
            XCTAssertEqual(plan.calms, art.flagEnd + art.flagOut, accuracy: 1e-9)
            XCTAssertGreaterThanOrEqual(plan.ends, plan.calms)
            XCTAssertLessThan(plan.ends, art.walkAt + Tokens.Kneel.backMost)
        }
    }

    func test換之前全部是舊的跟平常畫的一樣() throws {
        for size in EraSample.sizes {
            for (from, into) in EraSample.steps {
                let cue = EraSample.cue(from, into, size: size)
                let plan = try XCTUnwrap(PixelEraPlan(cue))
                for past in [-7.0, -0.01, 0] {
                    XCTAssertEqual(plan.tide(at: past), .old)
                    XCTAssertTrue(plan.showsOlds(at: past))
                    for block in plan.olds {
                        let full = PixelEraStand(rows: block.sprite.height)
                        XCTAssertEqual(plan.stand(block, at: past), full)
                    }
                    for row in 0 ..< cue.was.rows {
                        let usual = PixelEraRow(foot: cue.was.foot(row: row), pitch: cue.was.pitch)
                        XCTAssertEqual(plan.row(row, at: past), usual)
                    }
                    XCTAssertEqual(plan.corner(at: past), .old)
                    XCTAssertEqual(plan.plate(at: past), from)
                    checkQuiet(plan, at: past)
                }
                checkPlaces(plan.olds, era: from, grid: cue.was)
            }
        }
    }

    func test演完全部是新的跟平常畫的一樣() throws {
        for size in EraSample.sizes {
            for (from, into) in EraSample.steps {
                let cue = EraSample.cue(from, into, size: size)
                let plan = try XCTUnwrap(PixelEraPlan(cue))
                for past in [plan.calms, plan.ends, 100, .infinity] {
                    checkNew(plan, at: past)
                    checkQuiet(plan, at: past)
                }
                checkPlaces(plan.news, era: into, grid: cue.now)
            }
        }
    }

    func test又開始計時景直接是新的() throws {
        let plan = try EraSample.plan(.bronze, .iron)
        XCTAssertNil(plan.cut(at: plan.start - 1), "還在跪拜的交給跪拜收")
        XCTAssertNil(plan.cut(at: plan.start + plan.ends + 0.5))
        for past in [0, 0.5, 1.4, 3.2, 3.6, 6.1] {
            let next = try XCTUnwrap(plan.cut(at: plan.start + past))
            XCTAssertNil(next.cut(at: plan.start + past + 0.1))
            XCTAssertNotEqual(plan, next)
            checkNew(next, at: past + 0.001)
            checkQuiet(next, at: past + 0.001)
            XCTAssertEqual(PixelEraBeat.list(next).map(\.kind), [.calm, .end])
        }
    }

    func test減少動態一開始就是新的只有布條出現一下() throws {
        var cue = EraSample.cue(.farming, .bronze)
        cue.isStill = true
        let plan = try XCTUnwrap(PixelEraPlan(cue))
        XCTAssertEqual(plan.start, cue.kneel.cue.start)
        XCTAssertEqual(plan.past(5), 0)
        checkNew(plan, at: 0, notes: false)
        XCTAssertEqual(plan.banner(at: 0), 1)
        XCTAssertEqual(plan.banner(at: art.stillTime - 0.01), 1)
        XCTAssertNil(plan.banner(at: art.stillTime))
        XCTAssertTrue(plan.showsNote(at: art.stillTime))
        XCTAssertNil(plan.cut(at: plan.start + 1))
        XCTAssertEqual(PixelEraBeat.list(plan).map(\.kind), [.flag, .calm, .end])
        XCTAssertEqual(PixelEraBeat.list(plan).last?.time, art.stillTime)
        for index in 0 ..< 4 {
            let col = plan.folk(index, at: 0).gait.col
            XCTAssertEqual(plan.folk(index, at: 2).gait.col, col)
            XCTAssertEqual(plan.folk(index, at: 0.5).gait.lift, 0)
        }
        for layer in PixelEraLayer.allCases {
            XCTAssertTrue(plan.runs(layer).isEmpty)
        }
    }

    func test壞數字與零寬不當掉() throws {
        let bad: [CGFloat] = [0, -5, .nan, .infinity]
        for side in bad {
            for size in [CGSize(width: side, height: 2182), CGSize(width: 1206, height: side)] {
                var cue = EraSample.cue(.farming, .iron)
                cue.now = PixelFieldGrid(size: size, horizonY: side, displayScale: side, rows: 6)
                cue.was = PixelFieldGrid(size: size, horizonY: side, displayScale: side, rows: 4)
                let plan = try XCTUnwrap(PixelEraPlan(cue))
                for past in [-1, 0, 1, 2, 3.5, 4, 7, .nan, .infinity, -.infinity] {
                    EraSample.askAll(plan, at: past)
                }
            }
        }
        let broken = EraSample.cue(.stone, .farming, folk: 99, start: .nan)
        let plan = try XCTUnwrap(PixelEraPlan(broken))
        for past in [Double.nan, .infinity, -.infinity, 1e300, 1] {
            EraSample.askAll(plan, at: past)
            XCTAssertTrue(plan.past(past).map(\.isFinite) ?? true)
        }
    }

    func test兩份格子對不起來就照換後的不跳() throws {
        var cue = EraSample.cue(.farming, .bronze)
        cue.was = EraSample.grid(.farming, size: EraSample.sizes[1])
        let plan = try XCTUnwrap(PixelEraPlan(cue))
        XCTAssertEqual(plan.cue.was, plan.cue.now)
        XCTAssertFalse(plan.lanes.contains(where: \.moves))
    }

    func test時刻換成第幾秒收下之前與演完之後不算() throws {
        let plan = try EraSample.plan(.stone, .farming)
        XCTAssertEqual(plan.past(plan.start + 2) ?? 0, 2, accuracy: 1e-9)
        XCTAssertEqual(plan.past(1000) ?? 0, -plan.cue.kneel.rises, accuracy: 1e-9)
        XCTAssertNil(plan.past(900))
        XCTAssertNil(plan.past(plan.start + plan.ends + 5))
        XCTAssertNil(plan.past(.nan))
    }

    // MARK: 共用的

    private func checkNew(_ plan: PixelEraPlan, at past: Double, notes: Bool = true) {
        let now = plan.cue.now
        XCTAssertEqual(plan.tide(at: past), .new)
        XCTAssertFalse(plan.showsOlds(at: past))
        for block in plan.news {
            let full = PixelEraStand(rows: block.sprite.height)
            XCTAssertEqual(plan.stand(block, at: past), full)
        }
        for row in 0 ..< now.rows {
            let usual = PixelEraRow(foot: now.foot(row: row), pitch: now.pitch)
            XCTAssertEqual(plan.row(row, at: past), usual)
        }
        XCTAssertNil(plan.row(now.rows, at: past))
        for plot in 0 ..< TribeRule.plotCount {
            let patch = plan.patch(plot, at: past)
            XCTAssertTrue(patch == .usual || patch == .open(isFlash: false, isGold: false))
        }
        XCTAssertEqual(plan.corner(at: past), .new)
        XCTAssertEqual(plan.plate(at: past), plan.cue.into)
        XCTAssertEqual(plan.showsNote(at: past), notes)
        for index in plan.dyes.indices {
            XCTAssertTrue(plan.folk(index, at: past).isNew)
            XCTAssertFalse(plan.folk(index, at: past).isFlash)
        }
    }

    /// 樹已經開出來的那幾排不是換時代開的：不能先蓋起來再翻開
    func test樹先開的排換時代時一直是開的() throws {
        // 農耕第三排（12 起）：樹還沒開到，先蓋著再翻開
        var cue = EraSample.cue(.stone, .farming)
        cue.land = 2
        let usual = try XCTUnwrap(PixelEraPlan(cue))
        XCTAssertEqual(usual.patch(12, at: 0), .shut)
        XCTAssertNotNil(PixelEraPlan.opens(12, cue: cue))
        cue.land = 3
        let early = try XCTUnwrap(PixelEraPlan(cue))
        for plot in 0 ..< TribeRule.plotCount {
            XCTAssertNil(PixelEraPlan.opens(plot, cue: cue), "\(plot)")
            XCTAssertEqual(early.patch(plot, at: 0), .usual, "\(plot)")
        }
    }

    /// 沒有布條、煙火、灰、震、多的火
    private func checkQuiet(_ plan: PixelEraPlan, at past: Double) {
        XCTAssertNil(plan.banner(at: past))
        XCTAssertEqual(plan.plateHop(at: past), 0)
        XCTAssertTrue(plan.sparks(at: past).isEmpty)
        XCTAssertTrue(plan.dust(at: past, isSkyline: true).isEmpty)
        XCTAssertTrue(plan.dust(at: past, isSkyline: false).isEmpty)
        XCTAssertEqual(plan.shake(at: past), 0)
        XCTAssertEqual(plan.flare(at: past), 0)
    }

    /// 每一塊擺的地方與先後跟 PixelFieldPainter.drawHorizon 一樣
    private func checkPlaces(_ blocks: [PixelEraBlock], era: TribeEra, grid: PixelFieldGrid) {
        let decor = PixelArtScenery.decor(era)
        var spots: [Int] = []
        if let tile = decor.tile {
            spots = Array(stride(from: 0, to: grid.cols + 1, by: tile.width))
        }
        let walls = spots.count
        spots += decor.far.map { grid.col($0.share, width: $0.sprite.width) }
        XCTAssertEqual(blocks.map(\.col), spots)
        XCTAssertEqual(blocks.dropFirst(walls).map(\.sprite), decor.far.map(\.sprite))
        XCTAssertTrue(blocks.prefix(walls).allSatisfy { $0.sprite == decor.tile })
    }
}
