@testable import Douzhang
import XCTest

private let art = Tokens.Era.self

/// 換時代的天地遮罩、地平線那一排、地塊。
final class PixelEraSceneTests: XCTestCase {
    // MARK: 擴散的圈

    func test圈的半徑照原型() {
        let wave = PixelEraWave(grid: EraSample.grid(.farming))
        XCTAssertEqual(wave.middle, 75)
        XCTAssertEqual(wave.reach, 300)
        XCTAssertEqual(wave.radius(at: 0.85), 0)
        XCTAssertEqual(wave.radius(at: 0.85 + 0.675), 300 * pow(0.5, 1.7), accuracy: 1e-9)
        XCTAssertEqual(wave.radius(at: 2.2), 300, accuracy: 1e-9)
        XCTAssertEqual(wave.swept(away: 0), 0.85)
        XCTAssertEqual(wave.swept(away: 300), 2.2, accuracy: 1e-9)
        for away in stride(from: 1.0, through: 299, by: 7) {
            XCTAssertEqual(wave.radius(at: wave.swept(away: away)), away, accuracy: 1e-6)
        }
    }

    func test圈越來越大左右一樣寬擴完蓋滿整個畫面() {
        for size in EraSample.sizes + [CGSize(width: 1200, height: 9000)] {
            let grid = EraSample.grid(.iron, size: size)
            let wave = PixelEraWave(grid: grid)
            let bands = wave.bands.count
            XCTAssertGreaterThanOrEqual(bands * art.waveBand * grid.unit, grid.heightPx)
            XCTAssertNil(wave.span(0, radius: 0))
            XCTAssertNil(wave.span(bands, radius: 100))
            var before = [Int](repeating: 0, count: bands)
            for past in stride(from: art.waveAt, through: 2.21, by: 1.0 / 60) {
                let radius = wave.radius(at: past)
                for index in 0 ..< bands {
                    let span = wave.span(index, radius: radius)
                    let cols = span?.cols ?? 0
                    XCTAssertGreaterThanOrEqual(cols, before[index])
                    XCTAssertGreaterThanOrEqual(span?.left ?? 0, 0)
                    before[index] = cols
                }
            }
            for index in 0 ..< bands {
                let row = (grid.heightPx / grid.unit) - (index + 1) * art.waveBand
                let whole = PixelEraSpan(row: row, left: 0, cols: grid.cols + 1)
                XCTAssertEqual(wave.span(index, radius: wave.reach), whole)
            }
        }
    }

    func test天地先舊的再疊新的最後只剩新的() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        XCTAssertEqual(plan.tide(at: 0.85), .old)
        // 跪拜那幾秒新的天地已經建好了：兩個半徑都是 0，一段都不露
        for past in [-3, 0, 0.85] {
            XCTAssertEqual(plan.radii(at: past), PixelEraRadii())
        }
        for index in plan.wave.bands.indices {
            XCTAssertNil(plan.wave.box(index, radius: 0, grid: plan.cue.now))
        }
        XCTAssertEqual(plan.tide(at: 2.2), .new)
        guard case let .spreading(radius, rim) = plan.tide(at: 1.4) else {
            return XCTFail("正在擴散")
        }
        XCTAssertEqual(rim ?? 0, radius + 2.4, accuracy: 1e-9)
        XCTAssertEqual(plan.tide(at: 2.199), .spreading(
            radius: plan.wave.radius(at: 2.199),
            rim: nil
        ))
    }

    // MARK: 地平線那一排

    func test舊的從中間往兩邊沉完了新的才立() throws {
        for (from, into) in EraSample.steps {
            let plan = try EraSample.plan(from, into)
            for block in plan.olds {
                XCTAssertGreaterThanOrEqual(block.goes, 0.45)
                XCTAssertLessThanOrEqual(block.goes, 0.45 + 0.05 + 0.35)
                XCTAssertEqual(plan.stand(block, at: 1.2).rows, 0)
            }
            let walls = plan.news.filter { $0.kind == .wall }
            let rights = walls.filter { $0.mid >= 75 }.map(\.goes)
            XCTAssertEqual(rights, rights.sorted())
            let lefts = walls.filter { $0.mid <= 75 }.map(\.goes)
            XCTAssertEqual(lefts, lefts.sorted(by: >))
            for block in plan.news {
                XCTAssertEqual(plan.stand(block, at: art.wallAt).rows, 0)
            }
            for wall in walls {
                XCTAssertGreaterThanOrEqual(wall.goes, 1.75)
                XCTAssertLessThanOrEqual(wall.goes, 2.5)
            }
        }
    }

    func test露出的列數只會往下沉或往上長() throws {
        let plan = try EraSample.plan(.bronze, .iron)
        for block in plan.olds + plan.news {
            var before = plan.stand(block, at: 0).rows
            for past in KneelSample.ticks(to: 4, from: 0) {
                let rows = plan.stand(block, at: past).rows
                XCTAssertTrue(block.isOld ? rows <= before : rows >= before)
                XCTAssertTrue((0 ... block.sprite.height).contains(rows))
                before = rows
            }
        }
    }

    func test最大的一座最後落定閃白壓一格() throws {
        for era in TribeEra.allCases {
            let count = PixelArtScenery.decor(era).far.count
            XCTAssertEqual(art.farOrder[era]?.sorted(), Array(0 ..< count))
        }
        let iron = try EraSample.plan(.bronze, .iron).news.filter { $0.kind == .big }
        XCTAssertEqual(iron.map(\.sprite), [PixelArtScenery.mountain])
        let plan = try EraSample.plan(.iron, .city)
        let big = try XCTUnwrap(plan.news.first { $0.kind == .big })
        XCTAssertEqual(big.sprite, PixelArtScenery.gatehouse)
        XCTAssertEqual(big.goes, 3.15)
        XCTAssertTrue(plan.news.allSatisfy { $0.kind == .big || $0.goes < big.goes })
        let landed = plan.stand(big, at: 3.15 + 0.26 + 0.04)
        XCTAssertEqual(landed, PixelEraStand(rows: 21, squash: 1, isFlash: true))
        XCTAssertEqual(plan.stand(big, at: 3.6), PixelEraStand(rows: 21))
        let far = plan.news.filter { $0.kind == .far }.map(\.goes).sorted()
        for (index, goes) in far.enumerated() {
            XCTAssertEqual(goes, 2.45 + 0.13 * Double(index), accuracy: 1e-9)
        }
    }

    func test佈景對不上順序表時照原本的先後() {
        XCTAssertEqual(PixelEraBlock.turns(.city, count: 2), [0, 1])
        XCTAssertEqual(PixelEraBlock.turns(.iron, count: 5), [4, 0, 2, 3, 1])
        XCTAssertEqual(PixelEraBlock.turns(.stone, count: 0), [])
    }

    // MARK: 地塊

    func test排數變了的一排一排跳過去近的先() throws {
        let steps: [(TribeEra, TribeEra)] = [
            (.farming, .bronze), (.bronze, .iron), (.farming, .iron),
        ]
        for (from, into) in steps {
            let plan = try EraSample.plan(from, into)
            XCTAssertEqual(plan.lanes.count, plan.cue.now.rows)
            for (back, near) in zip(plan.lanes, plan.lanes.dropFirst()) where !near.isFresh {
                XCTAssertGreaterThan(back.sweeps, near.sweeps)
            }
            for lane in plan.lanes {
                XCTAssertGreaterThan(lane.sweeps, art.waveAt)
                XCTAssertLessThan(lane.settles, art.rowAt, "翻開之前要停好")
                checkHop(plan, lane)
            }
        }
    }

    private func checkHop(_ plan: PixelEraPlan, _ lane: PixelEraLane) {
        let unit = plan.cue.now.unit
        var highest = 0
        for past in KneelSample.ticks(to: 3, from: 0) {
            guard let row = plan.row(lane.row, at: past) else { return XCTFail("少一排") }
            XCTAssertEqual((row.foot - lane.into) % unit, 0)
            XCTAssertGreaterThanOrEqual(row.foot, min(lane.from, lane.into))
            XCTAssertLessThanOrEqual(row.foot, max(lane.from, lane.into))
            highest = max(highest, row.lift)
        }
        XCTAssertEqual(highest, lane.moves ? 3 : 0)
        let landed = plan.row(lane.row, at: lane.sweeps + 0.35)
        XCTAssertEqual(landed?.squash, lane.moves ? 1 : 0)
        XCTAssertEqual(landed?.foot, lane.into)
        XCTAssertEqual(plan.row(lane.row, at: lane.sweeps + 0.03)?.isFlash, true)
        XCTAssertEqual(plan.row(lane.row, at: lane.sweeps + 0.08)?.isFlash, false)
    }

    func test原本沒有的那一排淡進來() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        let lane = plan.lanes[4]
        XCTAssertTrue(lane.isFresh)
        XCTAssertEqual(plan.row(4, at: 0)?.fade, 0)
        XCTAssertEqual(plan.row(4, at: lane.sweeps + 0.1)?.fade ?? 0, 0.5, accuracy: 1e-9)
        XCTAssertEqual(plan.row(4, at: lane.sweeps + 0.3)?.fade, 1)
    }

    func test六排換六排不跳閃完就停() throws {
        let plan = try EraSample.plan(.iron, .city)
        XCTAssertEqual(plan.lanes.count, 6)
        XCTAssertFalse(plan.lanes.contains { $0.moves || $0.isFresh })
        for lane in plan.lanes {
            XCTAssertEqual(lane.settles, lane.sweeps + art.houseFlash)
        }
        let last = plan.lanes.map(\.sweeps).max() ?? 0
        XCTAssertEqual(plan.runs(.plots).first?.upperBound, last + art.houseFlash)
    }

    func test跳的淡進來的不動的各自停好() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        for lane in plan.lanes {
            if lane.moves || lane.isFresh {
                let wait = lane.moves ? art.hopSquashEnd : art.rowFade
                XCTAssertEqual(lane.settles, lane.sweeps + wait)
            }
            let settled = plan.row(lane.row, at: lane.settles + 1e-6)
            XCTAssertEqual(settled, plan.row(lane.row, at: 3))
        }
    }

    func test多開的那排從中間往外翻開變金色() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        for plot in 0 ..< TribeRule.plotCount where plot / 6 != 3 {
            XCTAssertEqual(plan.patch(plot, at: 0), .usual)
        }
        let waits = [2, 1, 0, 0, 1, 2]
        for (column, wait) in waits.enumerated() {
            let opens = 3.4 + 0.16 * Double(wait)
            let plot = 18 + column
            XCTAssertEqual(plan.patch(plot, at: opens - 0.01), .shut)
            XCTAssertEqual(plan.patch(plot, at: opens + 0.05), .open(isFlash: true, isGold: true))
            XCTAssertEqual(plan.patch(plot, at: opens + 0.5), .open(isFlash: false, isGold: true))
            XCTAssertEqual(plan.patch(plot, at: opens + 1.61), .open(isFlash: false, isGold: false))
        }
    }

    func test跨兩個時代兩排一起翻開() throws {
        let plan = try EraSample.plan(.farming, .iron)
        let shut = (0 ..< TribeRule.plotCount).filter { plan.patch($0, at: 0) == .shut }
        XCTAssertEqual(shut, Array(18 ..< 30))
        XCTAssertEqual(plan.lanes.filter(\.isFresh).map(\.row), [4, 5])
    }
}
