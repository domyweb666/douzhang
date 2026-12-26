@testable import Douzhang
import XCTest

private let art = Tokens.Era.self

/// 換時代的營火、震、右下角、灰、煙火、布條、牌子，與什麼時候叫畫面做什麼。
final class PixelEraShowTests: XCTestCase {
    func test營火竄高擴散之後收掉() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        XCTAssertEqual(plan.flare(at: 0.15), 0.5, accuracy: 1e-9)
        XCTAssertEqual(plan.flare(at: 0.3), 1)
        XCTAssertEqual(plan.flare(at: 1.35), 1)
        XCTAssertEqual(plan.flare(at: 1.75), 0.5, accuracy: 1e-9)
        XCTAssertEqual(plan.flare(at: 2.16), 0)
        XCTAssertEqual(PixelEraPlan.flames(1, time: 0).map(\.lift), [3, 7, 3])
        XCTAssertTrue(PixelEraPlan.flames(1, time: 1.9).allSatisfy { (0 ... 3).contains($0.step) })
        XCTAssertTrue(PixelEraPlan.flames(0.2, time: 0).isEmpty)
        XCTAssertEqual(PixelEraPlan.embers(1, at: 0.5).count, 16)
        XCTAssertTrue(PixelEraPlan.embers(0, at: 0.5).isEmpty)
        XCTAssertEqual(PixelEraPlan.glow(1, row: 0), 30)
        XCTAssertGreaterThan(PixelEraPlan.glow(1, row: art.glowRows), 0)
        XCTAssertEqual(PixelEraPlan.glow(0, row: 0), 0)
    }

    func test地面微微震最大的一座落定往下震() throws {
        let plan = try EraSample.plan(.bronze, .iron)
        XCTAssertEqual(plan.shake(at: 0.04), 0)
        XCTAssertEqual(plan.shake(at: 0.07), 1)
        XCTAssertEqual(plan.shake(at: 0.12), -1)
        XCTAssertEqual(plan.shake(at: 1), 0)
        XCTAssertEqual(plan.shake(at: 3.43), 3)
        XCTAssertEqual(plan.shake(at: 3.48), -2)
        XCTAssertEqual(plan.shake(at: 3.52), 1)
        XCTAssertEqual(plan.shake(at: 3.55), 0)
    }

    func test右下角先收掉再換新的() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        XCTAssertEqual(plan.corner(at: 0.74), .old)
        XCTAssertEqual(plan.corner(at: 0.76), .empty)
        XCTAssertEqual(plan.corner(at: 3.44), .empty)
        XCTAssertEqual(plan.corner(at: 3.46), .new)
        let dust = plan.dust(at: 3.5, isSkyline: false).filter { $0.line == .front }
        XCTAssertEqual(dust.map(\.motes.count), [7])
    }

    func test灰照舊的新的分顏色翻開的地在那一排() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        let sinks = plan.dust(at: 0.7, isSkyline: true)
        XCTAssertFalse(sinks.isEmpty)
        XCTAssertTrue(sinks.allSatisfy { $0.tone == .old && $0.motes.count == 3 })
        let rises = plan.dust(at: 2.1, isSkyline: true)
        XCTAssertFalse(rises.isEmpty)
        XCTAssertTrue(rises.allSatisfy { $0.tone == .new })
        let big = plan.dust(at: 3.4, isSkyline: true)
        XCTAssertEqual(big.map(\.motes.count).max(), 14)
        let opened = plan.dust(at: 3.42, isSkyline: false)
        XCTAssertEqual(opened.map(\.line), [.row(3), .row(3)])
    }

    func test煙火三發升空炸開散掉() throws {
        let plan = try EraSample.plan(.iron, .city)
        XCTAssertTrue(plan.sparks(at: 3.54).isEmpty)
        let rising = plan.sparks(at: 3.6)
        XCTAssertEqual(rising.map(\.tone), [.trail])
        XCTAssertEqual(rising.first?.motes.map(\.col), Array(repeating: 16, count: 8))
        let burst = plan.sparks(at: 3.55 + 0.28 + 0.05)
        // 一圈一組
        XCTAssertEqual(burst.map(\.tone), [.burst(0), .core])
        XCTAssertEqual(burst.map(\.motes.count), [18, 10])
        XCTAssertTrue(burst.flatMap(\.motes).allSatisfy { $0.side == 2 })
        XCTAssertTrue(plan.sparks(at: 4.6 + 0.28 + 0.96).isEmpty)
        for past in KneelSample.ticks(to: 6, from: 3.5) {
            let sparks = plan.sparks(at: past)
            XCTAssertLessThanOrEqual(sparks.count, 2 * 3)
            XCTAssertLessThanOrEqual(sparks.flatMap(\.motes).count, 28 * 3)
        }
    }

    func test布條展開收起牌子換字那一行最後才出來() throws {
        let plan = try EraSample.plan(.stone, .farming)
        XCTAssertNil(plan.banner(at: 3.39))
        XCTAssertEqual(plan.banner(at: 3.4), 0)
        XCTAssertEqual(plan.banner(at: 3.73), 1)
        XCTAssertEqual(plan.banner(at: 5.9), 1)
        XCTAssertEqual(plan.banner(at: 6.025) ?? 0, 0.5, accuracy: 1e-9)
        XCTAssertNil(plan.banner(at: 6.16))
        XCTAssertEqual(plan.plate(at: 3.39), .stone)
        XCTAssertEqual(plan.plate(at: 3.4), .farming)
        XCTAssertEqual(plan.plateHop(at: 3.41), 3)
        XCTAssertEqual(plan.plateHop(at: 3.48), 0)
        XCTAssertFalse(plan.showsNote(at: 5.89))
        XCTAssertTrue(plan.showsNote(at: 5.9))
    }

    func test每件事各一次照時刻排() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            let beats = PixelEraBeat.list(plan)
            XCTAssertEqual(beats.map(\.time), beats.map(\.time).sorted())
            let far = PixelArtScenery.decor(into).far.count - 1
            let kinds = beats.map(\.kind)
            for index in 0 ..< far {
                XCTAssertEqual(kinds.filter { $0 == .far(index) }.count, 1)
            }
            for kind in [PixelEraBeat.Kind.big, .flag, .calm, .end, .wall(6), .open(5), .pop(2)] {
                XCTAssertEqual(kinds.filter { $0 == kind }.count, 1, "\(kind)")
            }
            XCTAssertEqual(kinds.last, .end)
            XCTAssertEqual(beats.first { $0.kind == .flag }?.time, 3.4)
            XCTAssertEqual(beats.first { $0.kind == .big }?.time ?? 0, 3.39, accuracy: 1e-9)
        }
    }

    func test每一層停著的時候真的沒有在變() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            for (before, past) in pairs(to: plan.ends) {
                if !moves(plan, .tide, before, past) {
                    XCTAssertEqual(plan.tide(at: before), plan.tide(at: past))
                }
                if !moves(plan, .skyline, before, past) {
                    for block in plan.olds + plan.news {
                        XCTAssertEqual(plan.stand(block, at: before), plan.stand(block, at: past))
                    }
                    XCTAssertTrue(plan.dust(at: past, isSkyline: true).isEmpty, "\(past)")
                }
                if !moves(plan, .plots, before, past) {
                    for row in plan.lanes.indices {
                        XCTAssertEqual(plan.row(row, at: before), plan.row(row, at: past))
                    }
                    for plot in 0 ..< TribeRule.plotCount {
                        XCTAssertEqual(plan.patch(plot, at: before), plan.patch(plot, at: past))
                    }
                }
            }
        }
    }

    private func pairs(to end: Double) -> [(Double, Double)] {
        let ticks = KneelSample.ticks(to: end, from: 0)
        return Array(zip(ticks, ticks.dropFirst()))
    }

    /// 這兩格之間那一層是不是該在動
    private func moves(
        _ plan: PixelEraPlan,
        _ layer: PixelEraLayer,
        _ before: Double,
        _ past: Double
    ) -> Bool {
        plan.runs(layer).contains { $0.overlaps(before ... past) }
    }
}
