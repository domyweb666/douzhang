@testable import Douzhang
import XCTest

/// 收下祭拜排好的那張表：什麼時候叫畫面做什麼，收掉之後還剩哪幾件。
final class PixelRiteBeatTests: XCTestCase {
    private func play(_ cue: PixelKneelCue, isStill: Bool = false) -> PixelKneelPlay {
        PixelKneelPlay(plan: PixelKneelPlan(cue), goods: .stone, isStill: isStill)
    }

    private func times(_ beats: [PixelRiteBeat], _ kind: PixelRiteBeat.Kind) -> [Double] {
        beats.filter { $0.kind == kind }.map(\.time)
    }

    func test照時刻排好轉完講話畫得少演完各一次() {
        for folk in [1, 3, 8] {
            for amount in [0, 5, 50, 200] {
                let show = play(KneelSample.cue(folk: folk, amount: amount))
                let beats = PixelRiteBeat.list(show)
                XCTAssertEqual(beats.map(\.time), beats.map(\.time).sorted())
                XCTAssertEqual(times(beats, .turned), [Tokens.Turn.over])
                XCTAssertEqual(times(beats, .greet), [show.landed])
                XCTAssertEqual(times(beats, .calm), [show.calms])
                XCTAssertEqual(times(beats, .end), [show.ends])
                XCTAssertEqual(beats.last?.kind, .end)
            }
        }
    }

    func test每包落地數字加一次最後一包剛好是真的數字() {
        for amount in [0, 1, 5, 25, 50, 73, 200] {
            let show = play(KneelSample.cue(folk: 3, amount: amount))
            let lands = PixelRiteBeat.list(show).compactMap { beat -> (Double, Int, Int)? in
                guard case let .land(index, left) = beat.kind else { return nil }
                return (beat.time, index, left)
            }
            XCTAssertEqual(lands.count, show.plan.drop.parcels.count)
            XCTAssertEqual(lands.map(\.1), Array(0 ..< lands.count))
            XCTAssertEqual(lands.last?.2 ?? 0, 0)
            XCTAssertEqual(lands.first?.0, show.plan.firstLand)
            var before = amount
            for (time, _, left) in lands {
                XCTAssertLessThanOrEqual(left, before)
                XCTAssertEqual(amount - left, show.plan.got(at: time))
                before = left
            }
        }
    }

    func test最後一拜震一次沒有物資就沒有落地那幾下() {
        for amount in [0, 50] {
            let show = play(KneelSample.cue(folk: 3, amount: amount))
            let beats = PixelRiteBeat.list(show)
            XCTAssertEqual(times(beats, .bowed), [show.plan.lastDown])
            let hits = times(beats, .dip(true))
            XCTAssertEqual(hits.count, show.plan.drop.parcels.count)
            XCTAssertEqual(times(beats, .dip(false)).count, hits.count)
            // 壓下去的時刻跟像素圖算的同一個，最後一定彈回來
            for hit in hits {
                XCTAssertTrue(show.plan.dips(at: hit + 0.001))
            }
            let last = beats.last { $0.kind == .dip(true) || $0.kind == .dip(false) }
            XCTAssertEqual(last?.kind, hits.isEmpty ? nil : .dip(false))
        }
    }

    func test落地的聲音一包比一包小聲() {
        XCTAssertEqual(PixelRiteBeat.loud(0), 1)
        XCTAssertEqual(PixelRiteBeat.loud(1), 0.85, accuracy: 0.001)
        for index in 1 ..< 6 {
            XCTAssertLessThan(PixelRiteBeat.loud(index), PixelRiteBeat.loud(index - 1))
        }
        XCTAssertEqual(PixelRiteBeat.loud(-2), 1)
    }

    func test減少動態只有講話與演完() {
        let beats = PixelRiteBeat.list(play(KneelSample.cue(folk: 3), isStill: true))
        XCTAssertEqual(beats.map(\.kind), [.greet, .calm, .end])
        XCTAssertEqual(beats.first?.time, 0)
        XCTAssertEqual(beats.last?.time, Tokens.Kneel.stillTime)
    }

    func test又開始計時只剩走回去() throws {
        for moment in [0.2, 0.9, 3, 7] {
            let show = play(KneelSample.cue(folk: 3))
            let next = try XCTUnwrap(show.cut(at: 1000 + moment))
            let beats = PixelRiteBeat.list(next)
            XCTAssertEqual(beats.map(\.kind), [.calm, .end], "\(moment)")
            XCTAssertGreaterThanOrEqual(beats[0].time, moment - 0.001)
        }
    }
}
