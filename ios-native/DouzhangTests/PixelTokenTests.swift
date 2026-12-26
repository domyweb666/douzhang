@testable import Douzhang
import XCTest

private let glow = Tokens.Glow.self

/// 收下的 +N：從原位接著動、碎成光點，中間沒有一格是空的，也不會兩個同時在。
final class PixelTokenTests: XCTestCase {
    private let marks = (0 ..< 9).flatMap { row in
        (0 ..< 12).map { PixelChipMark(col: $0, row: row) }
    }

    private func chips(_ drop: PixelDrop, at past: Double) -> [PixelChip] {
        drop.chips(marks, wide: 12, tall: 9, size: 2.25, at: past)
    }

    func test碎開之前看得到那一顆碎開之後看得到光點沒有空格() {
        for tapped in [true, false] {
            var cue = KneelSample.cue(folk: 3)
            cue.tapped = tapped
            cue.speed = tapped ? 0 : 300
            let drop = PixelKneelPlan(cue).drop
            XCTAssertEqual(drop.token(at: 0)?.row, drop.cue.from)
            for past in KneelSample.ticks(to: drop.burst + glow.chipLife) {
                let isWhole = drop.token(at: past) != nil
                XCTAssertNotEqual(isWhole, !chips(drop, at: past).isEmpty, "\(tapped) \(past)")
            }
            XCTAssertTrue(chips(drop, at: drop.tokenEnds + 0.01).isEmpty)
        }
    }

    func test光點上下不會超出畫的那一塊同一刻算兩次一樣() {
        let drop = PixelKneelPlan(KneelSample.cue(folk: 3)).drop
        let half = glow.chipField / 2
        for past in KneelSample.ticks(to: drop.tokenEnds) {
            let now = chips(drop, at: past)
            XCTAssertEqual(now, chips(drop, at: past))
            for chip in now {
                XCTAssertTrue((-half ..< half - 1).contains(chip.row), "\(past) \(chip.row)")
            }
        }
    }

    func test白光只有碎開那一下沒有物資就只淡掉() {
        let drop = PixelKneelPlan(KneelSample.cue(folk: 3)).drop
        XCTAssertNil(drop.cross(at: drop.burst - 0.01))
        XCTAssertEqual(drop.cross(at: drop.burst), Int(glow.crossFrom))
        XCTAssertNil(drop.cross(at: drop.burst + glow.crossTime + 0.001))
        let none = PixelKneelPlan(KneelSample.cue(folk: 3, amount: 0)).drop
        XCTAssertNotNil(none.token(at: none.tokenEnds - 0.01))
        XCTAssertNil(none.token(at: none.tokenEnds))
        XCTAssertNil(none.cross(at: none.burst))
        XCTAssertTrue(chips(none, at: none.burst).isEmpty)
    }

    func test螢幕上的位置換成格再換回來一樣() {
        let stage = PixelKneelStage(
            unit: 8,
            cols: 150,
            heightPx: 2187,
            horizonPx: 1272,
            scale: 3,
            left: 402,
            top: -20,
            width: 402,
            horizonY: 424
        )
        for y in [0.0, 262, 400.5] {
            XCTAssertEqual(stage.y(row: stage.row(y: y)), y, accuracy: 1e-9)
        }
    }
}
