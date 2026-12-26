@testable import Douzhang
import XCTest

private let art = Tokens.Era.self

/// 換時代的場景接到畫面要的：地塊畫在哪、遮罩的形狀、停著時的那一格、衣服、震。
final class PixelEraBoardTests: XCTestCase {
    // MARK: 頭尾跟平常一樣

    func test平常的地塊跟格子算的一樣() {
        for era in TribeEra.allCases {
            let grid = EraSample.grid(era)
            for plot in 0 ..< grid.shown {
                let row = PixelEraRow(foot: grid.foot(of: plot), pitch: grid.pitch)
                XCTAssertEqual(grid.usual(plot), PixelPlotSpot(index: plot, row: row))
            }
        }
    }

    func test開始前每一排跟舊的格子一樣演完跟新的一樣() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            for row in 0 ..< plan.cue.now.rows {
                let plot = row * TribeRule.gridColumns
                let before = try XCTUnwrap(plan.row(row, at: -.infinity))
                if row < plan.cue.was.rows {
                    XCTAssertEqual(before, plan.cue.was.usual(plot).row)
                    let gap = plan.cue.was.foot(row: row) - plan.cue.now.foot(row: row)
                    XCTAssertEqual(plan.slip(row, at: -.infinity), gap)
                } else {
                    XCTAssertEqual(before.fade, 0)
                }
                XCTAssertEqual(plan.row(row, at: .infinity), plan.cue.now.usual(plot).row)
                XCTAssertEqual(plan.slip(row, at: .infinity), 0)
            }
            XCTAssertEqual(plan.slip(-1, at: 1), 0)
            XCTAssertEqual(plan.slip(99, at: 1), 0)
        }
    }

    func test演完地平線那一排都站好沒有灰加號是平常的顏色() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            XCTAssertFalse(plan.showsOlds(at: .infinity))
            for block in plan.news {
                let whole = PixelEraStand(rows: block.sprite.height)
                XCTAssertEqual(plan.stand(block, at: .infinity), whole)
            }
            for block in plan.olds {
                let whole = PixelEraStand(rows: block.sprite.height)
                XCTAssertEqual(plan.stand(block, at: -.infinity), whole)
            }
            XCTAssertTrue(plan.dust(at: .infinity, isSkyline: true).isEmpty)
            for plot in 0 ..< TribeRule.plotCount where plan.patch(plot, at: 0) != .usual {
                XCTAssertEqual(plan.patch(plot, at: 0), .shut)
                XCTAssertEqual(
                    plan.patch(plot, at: .infinity),
                    .open(isFlash: false, isGold: false)
                )
            }
        }
    }

    // MARK: 遮罩

    func test遮罩一段接一段貼著底邊擴完蓋滿整個場景() throws {
        for size in EraSample.sizes {
            let grid = EraSample.grid(.iron, size: size)
            let wave = PixelEraWave(grid: grid)
            let boxes = wave.bands.indices.compactMap {
                wave.box($0, radius: wave.reach, grid: grid)
            }
            XCTAssertEqual(boxes.count, wave.bands.count)
            XCTAssertEqual(try XCTUnwrap(boxes.first).maxY, size.height, accuracy: 1e-6)
            XCTAssertLessThanOrEqual(try XCTUnwrap(boxes.last).minY, 0)
            for (low, high) in zip(boxes, boxes.dropFirst()) {
                XCTAssertEqual(low.minY, high.maxY, accuracy: 1e-6)
            }
            for box in boxes {
                XCTAssertLessThanOrEqual(box.minX, 0)
                XCTAssertGreaterThanOrEqual(box.maxX, size.width)
            }
            XCTAssertNil(wave.box(0, radius: 0, grid: grid))
        }
    }

    func test天地沒開始是零蓋滿是整張() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        XCTAssertEqual(plan.radii(at: 0), PixelEraRadii())
        XCTAssertEqual(plan.radii(at: .infinity), PixelEraRadii(shown: .infinity))
        let half = plan.radii(at: 1.4)
        XCTAssertEqual(half.shown, plan.wave.radius(at: 1.4))
        XCTAssertEqual(half.rim, half.shown + art.rimWide, accuracy: 1e-9)
        XCTAssertEqual(plan.radii(at: 2.199).rim, 0)
    }

    func test地平線那一條放得下最高的與每一陣灰() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            let band = plan.skylineBand
            let room = (band.foot - band.top) / plan.cue.now.unit
            for block in plan.olds + plan.news {
                XCTAssertLessThanOrEqual(block.sprite.height, room)
            }
            for past in stride(from: 0.0, through: 6.4, by: 1.0 / 60) {
                for mote in plan.dust(at: past, isSkyline: true).flatMap(\.motes) {
                    XCTAssertGreaterThanOrEqual(mote.row, -room)
                    XCTAssertLessThanOrEqual(mote.row + mote.side, 0)
                }
            }
        }
    }
}

/// 停著的時候畫哪一秒、村民的衣服、震。
final class PixelEraRestTests: XCTestCase {
    /// 地平線那一層與地塊那一層這一格要畫的全部
    private struct Look: Equatable {
        var stands: [PixelEraStand]
        var dust: [PixelEraDust]
        var rows: [PixelEraRow?]
        var patches: [PixelEraPatch]
    }

    private func look(_ plan: PixelEraPlan, _ layer: PixelEraLayer, at past: Double) -> Look {
        var look = Look(stands: [], dust: [], rows: [], patches: [])
        switch layer {
        case .tide: break
        case .skyline:
            let blocks = plan.showsOlds(at: past) ? plan.olds : plan.news
            look.stands = blocks.map { plan.stand($0, at: past) }.filter { $0.rows > 0 }
            look.dust = plan.dust(at: past, isSkyline: true)
        case .plots:
            look.rows = (0 ..< plan.cue.now.rows).map { plan.row($0, at: past) }
            look.patches = (0 ..< TribeRule.plotCount).map { plan.patch($0, at: past) }
        }
        return look
    }

    func test停著的那一段樣子都不變停在哪一秒都一樣() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            let play = PixelEraPlay(plan: plan)
            let beats = PixelEraBeat.list(plan)
            for (index, beat) in beats.enumerated() {
                play.follow(beat)
                // 每一刻之後、下一刻之前，停著的那一層照時鐘算的樣子要跟停著的一樣
                let next = index + 1 < beats.count ? beats[index + 1].time : beat.time + 1
                // 同一刻的幾件事一次做完，中間沒有畫面
                guard next > beat.time else { continue }
                for layer in PixelEraLayer.allCases where !play.paces[layer].isAwake {
                    let held = look(plan, layer, at: play.paces[layer].held)
                    for share in [0.1, 0.5, 0.9] {
                        let now = beat.time + (next - beat.time) * share
                        XCTAssertEqual(look(plan, layer, at: now), held, "\(from)到\(into) \(now)")
                    }
                }
            }
            XCTAssertEqual(play.ground, .new)
            for layer in PixelEraLayer.allCases {
                XCTAssertEqual(play.paces[layer], PixelEraPace(held: .infinity))
            }
        }
    }

    func test一層醒著的時候照時鐘剛醒的那一格不往回走() {
        var pace = PixelEraPace(isAwake: true, held: 0.85)
        XCTAssertEqual(pace.past(0.4), 0.85)
        XCTAssertEqual(pace.past(1.2), 1.2)
        XCTAssertEqual(pace.past(nil), 0.85)
        pace.isAwake = false
        XCTAssertEqual(pace.past(1.2), 0.85)
    }

    func test會動的那一層還沒開始照舊的演完照新的() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        let play = PixelEraPlay(plan: plan)
        XCTAssertEqual(play.scenePast(plan.start - 100), -.infinity)
        XCTAssertEqual(play.scenePast(plan.start + 1), 1, accuracy: 1e-9)
        XCTAssertEqual(play.scenePast(plan.start + 100), .infinity)
        XCTAssertEqual(play.scenePast(.nan), .infinity)
        XCTAssertEqual(plan.corner(at: -.infinity), .old)
        XCTAssertEqual(plan.plate(at: -.infinity), .farming)
        XCTAssertEqual(plan.plate(at: .infinity), .bronze)
        XCTAssertTrue(plan.sparks(at: .infinity).isEmpty)
        XCTAssertEqual(plan.flare(at: .infinity), 0)
        let cut = try PixelEraPlay(plan: XCTUnwrap(plan.cut(at: plan.start + 1)))
        XCTAssertEqual(cut.scenePast(plan.start + 0.5), .infinity)
    }

    func test衣服圈到才換收掉之後一格舊的都沒有() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        for index in plan.dyes.indices {
            for past in stride(from: -1.0, through: 6.4, by: 1.0 / 60) {
                let folk = plan.folk(index, at: past)
                let suit = plan.suit(index, at: past)
                XCTAssertEqual(suit.isNew, folk.isNew)
                XCTAssertEqual(suit.isFlash, folk.isFlash)
            }
            XCTAssertFalse(plan.suit(index, at: -.infinity).isNew)
            XCTAssertTrue(plan.suit(index, at: .infinity).isNew)
        }
        XCTAssertFalse(plan.suit(99, at: 0).isNew)
        XCTAssertTrue(plan.suit(99, at: 1).isNew)
        let cut = try XCTUnwrap(plan.cut(at: plan.start + 1))
        XCTAssertTrue(cut.suit(0, at: 0.5).isNew)
    }

    func test震照時間表一下一下挪最後回到原位() throws {
        let plan = try EraSample.plan(.bronze, .iron)
        let shakes = plan.shakes
        for (moment, next) in zip(shakes, shakes.dropFirst()) {
            let drop = plan.shake(after: moment, now: moment - 0.004)
            for share in [0.1, 0.5, 0.9] {
                let now = moment + (next - moment) * share
                XCTAssertEqual(plan.shake(at: now), drop, "\(now)")
            }
            XCTAssertLessThanOrEqual(drop, PixelEraPlan.shakeRoom.above)
            XCTAssertGreaterThanOrEqual(drop, -PixelEraPlan.shakeRoom.below)
        }
        XCTAssertEqual(try plan.shake(after: XCTUnwrap(shakes.last), now: 0), 0)
        XCTAssertEqual(plan.shake(after: 0.05, now: 9), 0)
    }
}
