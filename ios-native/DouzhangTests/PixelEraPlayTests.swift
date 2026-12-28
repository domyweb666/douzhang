@testable import Douzhang
import XCTest

/// 換時代走到哪、停著畫哪一秒、牌子與布條什麼時候換、地平線取低（時刻與樣子在 PixelEra*Tests）。
final class PixelEraPlayTests: XCTestCase {
    private func play(isStill: Bool = false) throws -> PixelEraPlay {
        var cue = EraSample.cue(.farming, .bronze)
        cue.isStill = isStill
        return try PixelEraPlay(plan: XCTUnwrap(PixelEraPlan(cue)))
    }

    /// 照表走到這一秒為止
    private func walk(_ play: PixelEraPlay, to time: Double) {
        for beat in PixelEraBeat.list(play.plan) where beat.time <= time {
            play.follow(beat)
        }
    }

    private func stage(lines: [Int] = []) -> PixelKneelStage {
        PixelKneelStage(
            unit: 8,
            cols: 150,
            heightPx: 2182,
            horizonPx: 1272,
            scale: 3,
            width: 402,
            lines: lines
        )
    }

    func test還沒開始都是舊的() throws {
        let play = try play()
        XCTAssertEqual(play.ground, .old)
        XCTAssertEqual(play.plate, .farming)
        XCTAssertFalse(play.showsBanner)
        XCTAssertFalse(play.showsNote)
        XCTAssertNotNil(play.scenery)
        for layer in PixelEraLayer.allCases {
            XCTAssertEqual(play.paces[layer], PixelEraPace())
        }
    }

    func test天地擴散時才兩張疊著() throws {
        let play = try play()
        walk(play, to: 1.4)
        XCTAssertEqual(play.ground, .both)
        walk(play, to: 2.3)
        XCTAssertEqual(play.ground, .new)
        XCTAssertFalse(play.paces.tide.isAwake)
    }

    func test牌子跟布條同一刻換布條開始收那一行才出來() throws {
        let play = try play()
        walk(play, to: Tokens.Era.flagAt - 0.01)
        XCTAssertEqual(play.plate, .farming)
        XCTAssertFalse(play.showsBanner)
        XCTAssertFalse(play.coversLine)
        walk(play, to: Tokens.Era.flagAt)
        XCTAssertEqual(play.plate, .bronze)
        XCTAssertTrue(play.showsBanner)
        XCTAssertTrue(play.coversLine)
        XCTAssertFalse(play.showsNote)
        walk(play, to: Tokens.Era.flagEnd)
        XCTAssertTrue(play.showsBanner)
        XCTAssertTrue(play.showsNote)
        XCTAssertFalse(play.coversLine)
        walk(play, to: play.plan.calms)
        XCTAssertFalse(play.showsBanner)
        XCTAssertTrue(play.showsNote)
    }

    /// 停著的那一段什麼都不在變，畫的要跟時鐘真的走到那裡一樣
    func test停著時畫的跟那一刻該有的一樣() throws {
        let play = try play()
        let plan = play.plan
        for beat in PixelEraBeat.list(plan) {
            play.follow(beat)
            guard case let .rests(layer) = beat.kind, !play.paces[layer].isAwake else { continue }
            let held = play.paces[layer].held
            XCTAssertGreaterThanOrEqual(held, beat.time)
            let next = plan.runs(layer).map(\.lowerBound).filter { $0 > beat.time }.min()
            if let next {
                XCTAssertLessThan(held, next)
            } else {
                XCTAssertEqual(held, .infinity)
            }
        }
    }

    func test剛醒來的那一格不往回走() {
        let awake = PixelEraPace(isAwake: true, held: 2)
        XCTAssertEqual(awake.past(1), 2)
        XCTAssertEqual(awake.past(2.5), 2.5)
        XCTAssertEqual(awake.past(nil), 2)
        XCTAssertEqual(PixelEraPace(held: 2).past(9), 2)
    }

    func test減少動態直接是新的只有布條() throws {
        let play = try play(isStill: true)
        XCTAssertNil(play.scenery)
        XCTAssertEqual(play.plate, .bronze)
        XCTAssertFalse(play.showsBanner)
        walk(play, to: 0)
        XCTAssertTrue(play.showsBanner)
        XCTAssertFalse(play.showsNote)
        walk(play, to: Tokens.Era.stillTime)
        XCTAssertFalse(play.showsBanner)
    }

    func test又開始計時直接是新的布條不出現() throws {
        let plan = try EraSample.plan(.farming, .bronze)
        let cut = try PixelEraPlay(plan: XCTUnwrap(plan.cut(at: plan.start + 4)))
        XCTAssertNil(cut.scenery)
        XCTAssertEqual(cut.plate, .bronze)
        XCTAssertFalse(cut.showsBanner)
        XCTAssertTrue(cut.showsNote)
    }

    func test定格的每一張都是那一秒的樣子() throws {
        let plan = try EraSample.plan(.iron, .city)
        for moment in PixelEraMoment.allCases {
            let play = PixelEraPlay(plan: plan, hold: moment.past)
            let isLate = moment == .land || moment == .cheer
            XCTAssertEqual(play.past(0), moment.past)
            XCTAssertEqual(play.showsBanner, isLate, moment.rawValue)
            XCTAssertEqual(play.plate, isLate ? .city : .iron, moment.rawValue)
            XCTAssertEqual(play.ground == .both, moment == .wave, moment.rawValue)
            XCTAssertFalse(play.showsNote)
        }
        var cue = EraSample.cue(.farming, .bronze)
        cue.isStill = true
        let still = try PixelEraPlay(plan: XCTUnwrap(PixelEraPlan(cue)), hold: 0)
        XCTAssertTrue(still.showsBanner)
    }

    func test格子變了重排走到哪照舊() throws {
        let play = try play()
        walk(play, to: Tokens.Era.flagAt)
        XCTAssertTrue(play.fitted(play.plan.cue.now).plan == play.plan)
        let small = EraSample.grid(.bronze, size: EraSample.sizes[1])
        let next = play.fitted(small)
        XCTAssertEqual(next.plan.cue.now, small)
        XCTAssertEqual(next.plan.cue.was, small.rowed(play.plan.cue.was.rows))
        XCTAssertTrue(next.paces === play.paces)
        XCTAssertEqual(next.plan.start, play.plan.start)
    }

    func test地平線取舊的與新的裡比較低的() {
        let usual = stage(lines: [1272, 1272, 1200, 1500, 1500])
        XCTAssertEqual(usual.lowered(for: .bronze), usual)
        let low = usual.lowered(for: .iron)
        XCTAssertEqual(low.horizonPx, 1500)
        XCTAssertLessThan(low.unit, usual.unit)
        let grid = low.grid(rows: 5)
        XCTAssertEqual(grid.horizonPx, 1500)
        XCTAssertEqual(grid.heightPx, usual.heightPx)
        XCTAssertEqual(grid.unit, low.unit)
        XCTAssertEqual(grid.cols, low.cols)
        // 沒量過的照原本的
        XCTAssertEqual(stage().lowered(for: .city), stage())
    }
}
