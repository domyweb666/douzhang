@testable import Douzhang
import XCTest

/// 首頁四態共用同一個場景：哪一態點得到什麼、讀屏念不念、停不停、地平線取哪個。
final class TribeSceneRuleTests: XCTestCase {
    private let all: [Phase] = [.idle, .focus, .bell, .rest]

    private func rule(
        _ phase: Phase,
        asks: Bool = false,
        built: Bool = false
    ) -> TribeSceneRule {
        TribeSceneRule(phase: phase, asksForPlot: asks, hasBuilt: built)
    }

    func test畫哪一態跟首頁換哪一頁同一個先後() {
        // 有在計時的就是計時中或鈴響，不管時鐘那一份慢了沒有
        for clock in all {
            for rests in [true, false] {
                let shown = TribeSceneRule.phase(hasFocus: true, hasRest: rests, clock: clock)
                XCTAssertEqual(shown, clock == .bell ? .bell : .focus)
            }
            XCTAssertEqual(
                TribeSceneRule.phase(hasFocus: false, hasRest: true, clock: clock),
                clock == .rest ? .rest : .idle
            )
            XCTAssertEqual(
                TribeSceneRule.phase(hasFocus: false, hasRest: false, clock: clock),
                .idle
            )
        }
    }

    func test待機點得到地塊() {
        for asks in [true, false] {
            for built in [true, false] {
                let idle = rule(.idle, asks: asks, built: built)
                XCTAssertTrue(idle.takesPlots)
                XCTAssertFalse(idle.opensWhole)
                XCTAssertFalse(idle.isSilent)
                XCTAssertFalse(idle.isLocked)
                XCTAssertFalse(idle.cheers)
            }
        }
    }

    func test休息整塊開整頁部落新手蓋第一樣時點地() {
        let rest = rule(.rest)
        XCTAssertTrue(rest.opensWhole)
        XCTAssertFalse(rest.takesPlots)
        XCTAssertTrue(rest.isSilent)
        XCTAssertTrue(rest.isLocked)
        let first = rule(.rest, asks: true)
        XCTAssertFalse(first.opensWhole)
        XCTAssertTrue(first.takesPlots)
        XCTAssertFalse(first.isSilent)
        XCTAssertFalse(first.isLocked)
        // 剛蓋好：點了開整頁，可是要拜、要輕震
        let built = rule(.rest, built: true)
        XCTAssertTrue(built.opensWhole)
        XCTAssertTrue(built.isSilent)
        XCTAssertFalse(built.isLocked)
    }

    func test計時中與鈴響只看不能點() {
        for phase in [Phase.focus, .bell] {
            for asks in [true, false] {
                for built in [true, false] {
                    let run = rule(phase, asks: asks, built: built)
                    XCTAssertTrue(run.isRunning)
                    XCTAssertFalse(run.takesPlots)
                    XCTAssertFalse(run.opensWhole)
                    XCTAssertTrue(run.isSilent)
                    XCTAssertTrue(run.isLocked)
                    XCTAssertEqual(run.cheers, phase == .bell)
                }
            }
        }
    }

    func test看不到的時候停著() {
        for phase in all {
            XCTAssertFalse(rule(phase).isPaused(away: false, covered: false))
            XCTAssertTrue(rule(phase).isPaused(away: true, covered: false))
            let covered = rule(phase).isPaused(away: false, covered: true)
            XCTAssertEqual(covered, phase == .idle || phase == .rest)
        }
    }

    func test看不到就把收下祭拜清掉() {
        XCTAssertFalse(TribeSceneRule.hidesKneel(away: false, covered: false, inBackground: false))
        XCTAssertTrue(TribeSceneRule.hidesKneel(away: true, covered: false, inBackground: false))
        XCTAssertTrue(TribeSceneRule.hidesKneel(away: false, covered: true, inBackground: false))
        XCTAssertTrue(TribeSceneRule.hidesKneel(away: false, covered: false, inBackground: true))
        XCTAssertTrue(TribeSceneRule.hidesKneel(
            away: false,
            covered: false,
            dialing: true,
            inBackground: false
        ))
    }

    func test不在計時中或看不到就把按開始那一段清掉() {
        XCTAssertFalse(TribeSceneRule.hidesSunup(.focus, away: false, inBackground: false))
        XCTAssertTrue(TribeSceneRule.hidesSunup(.focus, away: true, inBackground: false))
        XCTAssertTrue(TribeSceneRule.hidesSunup(.focus, away: false, inBackground: true))
        for phase in [Phase.idle, .bell, .rest] {
            XCTAssertTrue(TribeSceneRule.hidesSunup(phase, away: false, inBackground: false))
        }
    }

    func test只有計時中與鈴響照太陽的節奏重算() {
        let beats = all.map { rule($0).beat(running: 20, resting: 86400) }
        XCTAssertEqual(beats, [86400, 20, 20, 86400])
    }

    func test地平線演出期間不往上縮平常照新算的() {
        XCTAssertEqual(TribeSceneRule.horizon(400, floor: nil), 400)
        XCTAssertEqual(TribeSceneRule.horizon(400, floor: 430), 430)
        XCTAssertEqual(TribeSceneRule.horizon(450, floor: 430), 450)
        XCTAssertEqual(TribeSceneRule.horizon(400, floor: .nan), 400)
        XCTAssertEqual(TribeSceneRule.horizon(400, floor: .infinity), 400)
    }

    func test這一頁變矮時地平線跟著底邊走地面一樣高() throws {
        for scale: CGFloat in [2, 3] {
            for wide: CGFloat in [320, 402] {
                let floor = TribeFloor(groundPx: 910, width: wide)
                // 平常、多一行字、鍵盤頂上來
                for heightPx in [2182, 2121, 1303] {
                    let spot = floor.y(width: wide, heightPx: heightPx, scale: scale)
                    let line = try XCTUnwrap(spot)
                    XCTAssertEqual(heightPx - Int(line * scale), 910, "\(scale) \(heightPx)")
                }
            }
        }
    }

    func test寬不一樣就不算數比地面還矮的不管它() throws {
        let floor = TribeFloor(groundPx: 910, width: 402)
        XCTAssertNil(floor.y(width: 300, heightPx: 2182, scale: 3))
        XCTAssertNil(floor.y(width: 402, heightPx: 2182, scale: 0))
        let tiny = try XCTUnwrap(floor.y(width: 402, heightPx: 600, scale: 3))
        XCTAssertEqual(TribeSceneRule.horizon(40, floor: tiny), 40)
    }

    func test同一態講完才走回去換態的不重複叫() {
        for old in all {
            for new in all {
                let was = TribeTalkMark(phase: old, isTalking: true)
                let now = TribeTalkMark(phase: new, isTalking: false)
                let same = old == new && (new == .idle || new == .rest)
                XCTAssertEqual(now.hushes(after: was), same, "\(old) \(new)")
                // 本來就沒話、開始講話：都不叫
                XCTAssertFalse(was.hushes(after: now))
                XCTAssertFalse(now.hushes(after: now))
                XCTAssertFalse(was.hushes(after: was))
            }
        }
    }
}
