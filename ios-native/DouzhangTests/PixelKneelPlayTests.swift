@testable import Douzhang
import XCTest

private let glow = Tokens.Glow.self

/// 收下祭拜接上畫面那一段：排給場景的數字、還在不在演、又開始計時、多久畫一次，還有灰與光點。
final class PixelKneelPlayTests: XCTestCase {
    /// 三倍螢幕、402 點寬、一格 8 個像素；場景從螢幕最上面開始
    private let stage = PixelKneelStage(
        unit: 8,
        cols: 150,
        heightPx: 2182,
        horizonPx: 1272,
        scale: 3,
        width: 402
    )

    private func play(_ cue: PixelKneelCue, isStill: Bool = false) -> PixelKneelPlay {
        PixelKneelPlay(plan: PixelKneelPlan(cue), goods: .stone, isStill: isStill)
    }

    func test按鈕從原位掉拖曳從放手的地方照放手的速度掉() {
        let tapped = stage.cue(start: 5, folk: 3, amount: 50, home: 262, thrown: nil)
        XCTAssertEqual(tapped.rows, 272)
        XCTAssertEqual(tapped.horizon, 159)
        XCTAssertEqual(tapped.from, 272 - (2182.0 - 786) / 8, accuracy: 0.001)
        XCTAssertTrue(tapped.tapped)
        XCTAssertEqual(tapped.speed, 0)
        let thrown = stage.cue(start: 5, folk: 3, amount: 50, home: 262, thrown: (400, 800))
        XCTAssertFalse(thrown.tapped)
        XCTAssertGreaterThan(thrown.from, tapped.from)
        XCTAssertEqual(thrown.speed, 300, accuracy: 0.001)
        // 沒量到原位：在地平線上面碎開的地方
        let lost = stage.cue(start: 5, folk: 3, amount: 50, home: nil, thrown: nil)
        XCTAssertEqual(lost.from, 159 - Tokens.Kneel.splitLift)
    }

    func test收下前後那一點點與演完之後怎麼算() {
        let show = play(KneelSample.cue(folk: 3))
        XCTAssertEqual(show.past(1002), 2)
        // 場景的時刻比收下早一點點：還在鈴響的樣子
        XCTAssertEqual(show.past(999.8) ?? 0, -0.2, accuracy: 0.001)
        // 手機時鐘被改：當作沒在演
        XCTAssertNil(show.past(900))
        XCTAssertNil(show.past(1000 + show.ends + 5))
        XCTAssertNil(show.past(.nan))
        XCTAssertLessThan(show.calms, show.ends)
    }

    func test減少動態站在畫面上本來的地方俯身() {
        let cue = KneelSample.cue(folk: 3)
        let show = play(cue, isStill: true)
        XCTAssertEqual(show.ends, Tokens.Kneel.stillTime)
        XCTAssertEqual(show.landed, 0)
        XCTAssertEqual(show.past(10), 0)
        for index in 0 ..< 3 {
            let gait = show.gait(index, at: 0, frozen: 990)
            XCTAssertEqual(gait.col, PixelStroll.col(index, time: 990, cols: 150))
            XCTAssertEqual(gait.move, .lean)
        }
        XCTAssertNil(show.cut(at: 1000))
    }

    func test又開始計時從當下的位置走回去不用跳的() throws {
        for asks in [false, true] {
            for moment in [0.2, 1, 2.5, 5, 7.6, 8.4, 9] {
                var cue = KneelSample.cue(folk: asks ? 1 : 8)
                cue.asker = asks ? 43 : nil
                let show = play(cue)
                guard moment < show.ends else { continue }
                let next = try XCTUnwrap(show.cut(at: 1000 + moment))
                XCTAssertNil(next.plan.cue.asker)
                XCTAssertEqual(next.plan.cut ?? -1, moment, accuracy: 0.001)
                for index in 0 ..< cue.folk {
                    let was = show.gait(index, at: moment, frozen: 0).col
                    let now = next.gait(index, at: moment, frozen: 0).col
                    XCTAssertEqual(was, now, accuracy: 0.6, "\(asks) \(moment) \(index)")
                    var before = now
                    for past in KneelSample.ticks(to: next.ends + 1, from: moment) {
                        let here = next.gait(index, at: past, frozen: 0).col
                        XCTAssertLessThan(abs(here - before), 1.5, "\(asks) \(moment) \(past)")
                        before = here
                    }
                }
            }
        }
        let done = play(KneelSample.cue(folk: 3))
        XCTAssertNil(done.cut(at: 1000 + done.ends + 0.5))
    }

    func test多久重畫一次() {
        func gap(
            _ show: PixelKneelPlay?,
            walks: Bool = false,
            rites: Bool = false,
            slow: Bool = false
        ) -> Double {
            PixelKneelPlay.gap(show, isWalking: walks, isRiting: rites, isFocusing: slow)
        }
        var show = play(KneelSample.cue(folk: 3))
        XCTAssertEqual(gap(show, slow: true), 1.0 / 60)
        show.isCalm = true
        XCTAssertEqual(gap(show), 1.0 / 30)
        XCTAssertEqual(gap(nil), Tokens.Stroll.redraw)
        XCTAssertEqual(gap(nil, slow: true), Tokens.TribeArt.walkBeat)
        XCTAssertEqual(gap(nil, rites: true), Tokens.TribeArt.riteBeat)
        XCTAssertEqual(gap(nil, walks: true, rites: true), 1.0 / 60)
    }

    func test截圖定格的三個時刻各看得到該看的() {
        for (folk, amount) in [(1, 25), (3, 50), (8, 5)] {
            let plan = PixelKneelPlan(KneelSample.cue(folk: folk, amount: amount))
            let land = PixelKneelMoment.land.past(in: plan)
            XCTAssertFalse(plan.landDust(at: land).isEmpty)
            XCTAssertTrue(plan.parcels(at: land).allSatisfy { !$0.isFalling })
            let down = PixelKneelMoment.down.past(in: plan)
            XCTAssertFalse(plan.rings(at: down).isEmpty)
            XCTAssertTrue((0 ..< folk).contains { plan.gait($0, at: down).move == .down })
        }
        let plan = PixelKneelPlan(KneelSample.cue(folk: 8))
        let store = PixelKneelMoment.store.past(in: plan)
        let rest = Double(plan.cue.cols / 2) - 20
        XCTAssertTrue(plan.parcels(at: store).contains { $0.col < rest })
        let show = PixelKneelPlay(plan: plan, goods: .stone, hold: store)
        XCTAssertEqual(show.past(0), store)
        XCTAssertNil(show.cut(at: 1005))
    }

    func test灰先高後低時間到就沒了同一刻算兩次一樣() {
        let puff = PixelPuff(mid: 75, foot: 200, reach: 5, count: 7, seed: 3)
        XCTAssertTrue(PixelDust.puff(puff, at: -0.01).isEmpty)
        XCTAssertTrue(PixelDust.puff(puff, at: glow.puffTime + 0.01).isEmpty)
        for past in stride(from: 0, through: glow.puffTime, by: 0.02) {
            let motes = PixelDust.puff(puff, at: past)
            XCTAssertEqual(motes.count, 7)
            XCTAssertEqual(motes, PixelDust.puff(puff, at: past))
            for mote in motes {
                XCTAssertTrue((190 ... 200).contains(mote.row + mote.side))
                XCTAssertTrue((55 ... 95).contains(mote.col))
            }
        }
    }

    func test光點只在光亮著的時候有額頭貼地才有光圈() {
        let plan = PixelKneelPlan(KneelSample.cue(folk: 3))
        XCTAssertTrue(plan.motes(at: 0).isEmpty)
        XCTAssertTrue(plan.motes(at: plan.ends + 1).isEmpty)
        for past in KneelSample.ticks(to: plan.ends) {
            for mote in plan.motes(at: past) + plan.rings(at: past) {
                XCTAssertTrue((0.0 ... 1).contains(mote.fade), "\(past)")
                XCTAssertTrue((0 ..< 150).contains(mote.col))
            }
        }
        XCTAssertTrue(plan.rings(at: plan.downs[0] - 0.01).isEmpty)
        XCTAssertEqual(plan.rings(at: plan.downs[0] + 0.1).count, glow.ringDots)
        XCTAssertFalse(plan.bowDust(at: plan.lastDown + 0.2, foot: 268).isEmpty)
        // 收掉之後不再有新的灰與光圈
        var cut = plan
        cut.cut = plan.downs[1] - 0.1
        XCTAssertTrue(cut.rings(at: plan.downs[1] + 0.1).allSatisfy { $0.fade < 0.1 })
        XCTAssertTrue(cut.bowDust(at: plan.lastDown + 0.2, foot: 268).isEmpty)
    }

    func test營火四張輪流火星往上飄越高越淡() {
        let times: [Double] = (0 ..< 40).map { (turn: Int) -> Double in
            800_000_000 + Double(turn) * 0.1
        }
        let steps = Set(times.map { PixelDust.fireStep($0) })
        XCTAssertEqual(steps, [0, 1, 2, 3])
        XCTAssertEqual(PixelDust.fireStep(.nan), 0)
        for tick in 0 ..< 200 {
            let motes = PixelDust.embers(Double(tick) * 0.12)
            XCTAssertEqual(motes.count, glow.embers)
            for mote in motes {
                XCTAssertTrue((-21 ... -10).contains(mote.row))
                XCTAssertTrue((0.0 ... 1).contains(mote.fade))
            }
        }
        XCTAssertTrue(PixelDust.embers(.infinity).isEmpty)
    }
}
