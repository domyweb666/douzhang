@testable import Douzhang
import XCTest

/// 村民平常怎麼走：側身、會停、步子錯開；送物資時跑過去的小拜；收下後換頁的銜接。
final class PixelStrollTests: XCTestCase {
    private let beat = Tokens.TribeArt.walkBeat

    func test走到哪永遠在畫面裡一拍走不到四格() {
        for start in [0.0, 800_000_000] {
            for index in 0 ..< 8 {
                for tick in 0 ..< 1500 {
                    let time = start + Double(tick) * beat
                    let here = PixelStroll.col(index, time: time, cols: 150)
                    let next = PixelStroll.col(index, time: time + beat, cols: 150)
                    XCTAssertTrue((0 ... 142).contains(here))
                    XCTAssertLessThan(abs(next - here), 4, "\(index) \(tick)")
                }
            }
        }
    }

    func test會停下來站著也會往兩邊走臉朝走的方向() {
        for index in 0 ..< 8 {
            var rests = 0
            var lefts = 0
            var rights = 0
            for tick in 0 ..< 2000 {
                let time = Double(tick) * 0.25
                let gait = PixelStroll.gait(index, time: time, cols: 150)
                let next = PixelStroll.col(index, time: time + 0.3, cols: 150)
                let last = PixelStroll.col(index, time: time - 0.3, cols: 150)
                if gait.move == .front {
                    rests += 1
                    XCTAssertLessThan(abs(next - last), 0.8)
                } else {
                    XCTAssertTrue(gait.move == .stand || gait.move == .step)
                    // 轉彎的那一下看前後的位置會差一點點，差很多才算臉朝錯邊
                    XCTAssertFalse(gait.isLeft ? next - last > 0.5 : last - next > 0.5)
                    lefts += gait.isLeft ? 1 : 0
                    rights += gait.isLeft ? 0 : 1
                }
            }
            XCTAssertTrue((200 ... 900).contains(rests), "\(index) \(rests)")
            XCTAssertGreaterThan(lefts, 200, "\(index)")
            XCTAssertGreaterThan(rights, 200, "\(index)")
        }
    }

    /// 靠近換腳那一刻的不看：浮點數會差一點點
    private func isClear(_ index: Int, _ time: Double) -> Bool {
        let beats = time / Tokens.Stroll.footBeat + Double(index) * Tokens.Stroll.footPhase
        return (0.05 ..< 0.95).contains(PixelStroll.fraction(beats))
    }

    func test走路時每零點二四秒換一次腳() {
        let foot = Tokens.Stroll.footBeat
        XCTAssertEqual(foot, 0.24)
        var seen = 0
        for start in [0.0, 800_000_000] {
            for index in 0 ..< 8 {
                for tick in 0 ..< 2000 {
                    let time = start + Double(tick) * 0.07
                    guard isClear(index, time) else { continue }
                    let moves = (0 ..< 3).map {
                        PixelStroll.gait(index, time: time + Double($0) * foot, cols: 150).move
                    }
                    guard !moves.contains(.front) else { continue }
                    seen += 1
                    XCTAssertNotEqual(moves[0], moves[1], "\(index) \(time)")
                    XCTAssertEqual(moves[0], moves[2], "\(index) \(time)")
                }
            }
        }
        XCTAssertGreaterThan(seen, 5000)
    }

    func test待機重畫得夠勤一次走不到一格計時中照舊省電() {
        let usual = PixelStroll.gap(isFocusing: false)
        XCTAssertEqual(usual, 0.12)
        XCTAssertEqual(PixelStroll.gap(isFocusing: true), Tokens.TribeArt.walkBeat)
        // 一隻腳踩著的時候至少畫得到兩次，不會漏掉一步
        XCTAssertLessThanOrEqual(usual * 2, Tokens.Stroll.footBeat)
        // 鈴響時離地那一段也畫得到
        let hop = (Tokens.Stroll.cheerHopInto - Tokens.Stroll.cheerHopFrom)
            / Tokens.Stroll.cheerRate
        XCTAssertLessThan(usual, hop)
        for index in 0 ..< 8 {
            for tick in 0 ..< 4000 {
                let time = 800_000_000 + Double(tick) * usual
                let here = PixelStroll.col(index, time: time, cols: 150)
                let next = PixelStroll.col(index, time: time + usual, cols: 150)
                XCTAssertLessThan(abs(next - here), 1, "\(index) \(tick)")
            }
        }
    }

    func test步子不會全村同一拍() {
        var mixed = 0
        for tick in 0 ..< 300 {
            let moves = (0 ..< 8).map {
                PixelStroll.gait($0, time: Double(tick) * beat, cols: 150).move
            }
            mixed += Set(moves).count > 1 ? 1 : 0
        }
        XCTAssertGreaterThan(mixed, 290)
    }

    func test等著收下時會跳而且各跳各的() {
        var together = 0
        for tick in 0 ..< 600 {
            let gaits = (0 ..< 3).map {
                PixelStroll.cheer($0, time: Double(tick) / 60, cols: 150)
            }
            XCTAssertTrue(gaits.allSatisfy { $0.lift == 0 || $0.move == .raise })
            together += gaits.allSatisfy { $0.lift == 1 } ? 1 : 0
        }
        XCTAssertEqual(together, 0)
    }

    func test壞掉的時刻與太窄的畫面有定義() {
        for broken in [Double.nan, .infinity, -.infinity] {
            XCTAssertEqual(PixelStroll.gait(0, time: broken, cols: 150).col, 0)
            XCTAssertEqual(PixelStroll.cheer(0, time: broken, cols: 150).col, 0)
        }
        XCTAssertEqual(PixelStroll.col(3, time: 5, cols: 0), 0)
        XCTAssertEqual(PixelGait(col: .nan, move: .down).left(width: 14, cols: 150), 0)
        XCTAssertTrue((0 ..< 50).allSatisfy { (0 ..< 1).contains(PixelStroll.scatter($0)) })
    }

    // MARK: 送物資時的小拜

    private func visit(
        full: Bool,
        target: Double = 0.4,
        start: Double = 1000,
        cheers: Bool = false
    ) -> PixelVisitPlan {
        let worship = PixelWorship(plot: 8, full: full, seq: 1, cheers: cheers)
        let rite = PixelRite(worship: worship, start: start, target: target)
        return PixelVisitPlan(rite, count: 8, cols: 150)
    }

    func test小拜用跑的過去不瞬移不穿過拜三次再走回來() {
        for start in KneelSample.starts {
            for target in [0.0, 0.4, 1] {
                let plan = visit(full: true, target: target, start: start)
                XCTAssertEqual(plan.order.count, 8)
                var before = plan.order.map { plan.gait($0, at: 0).col }
                XCTAssertEqual(before, before.sorted())
                for past in KneelSample.ticks(to: plan.ends + 1, from: 0) {
                    let now = plan.order.map { plan.gait($0, at: past).col }
                    for (old, new) in zip(before, now) {
                        XCTAssertLessThanOrEqual(abs(new - old), KneelSample.most(cols: 150))
                    }
                    if past < plan.rises {
                        XCTAssertEqual(now, now.sorted(), "\(start) \(past)")
                    }
                    before = now
                }
            }
        }
        let plan = visit(full: true)
        let moves = KneelSample.ticks(to: plan.rises - 0.001, from: plan.begins).map {
            plan.gait(0, at: $0).move
        }
        let bows = zip(moves, moves.dropFirst()).filter { $0 != .bow && $1 == .bow }.count
        XCTAssertEqual(bows, Tokens.TribeArt.riteBows)
    }

    func test只送一部分最近的兩個去其他人照常走() {
        let plan = visit(full: false)
        XCTAssertEqual(plan.order.count, Tokens.TribeArt.riteFew)
        for index in 0 ..< 8 where !plan.order.contains(index) {
            let usual = PixelStroll.gait(index, time: 1001, cols: 150)
            XCTAssertEqual(plan.gait(index, at: 1), usual)
        }
    }

    func test剛蓋好先在原地輪流跳全部跳完才跑() {
        let plan = visit(full: true, cheers: true)
        let hops = PixelLayers.cheerEnds(8)
        XCTAssertTrue(plan.dashes.allSatisfy { $0.goes >= hops })
        for index in plan.order {
            let from = plan.gait(index, at: 0).col
            let gaits = KneelSample.ticks(to: hops, from: 0).map { plan.gait(index, at: $0) }
            XCTAssertTrue(gaits.allSatisfy { $0.col == from })
            XCTAssertEqual(gaits.map(\.lift).max(), 2)
            XCTAssertEqual(gaits.first { $0.lift > 0 }?.move, .raise)
        }
        // 沒有先看到蓋房子的（樹上點亮、只送一部分）不跳
        let plain = visit(full: true)
        XCTAssertNil(plain.hop(0, at: 0.1))
    }

    // MARK: 換頁的銜接

    func test太陽弧線與字從鈴響接到休息() {
        XCTAssertEqual(PixelTurn.sun(0), 0)
        XCTAssertEqual(PixelTurn.sun(1.2), 1)
        XCTAssertEqual(PixelTurn.arcGone(0, cells: 57), 0)
        XCTAssertEqual(PixelTurn.arcGone(1, cells: 57), 57)
        XCTAssertEqual(PixelTurn.arcGone(1, cells: -3), 0)
        XCTAssertEqual([PixelTurn.bell(0), PixelTurn.rest(0), PixelTurn.cloud(0)], [1, 0, 0])
        XCTAssertEqual([PixelTurn.bell(1), PixelTurn.rest(1), PixelTurn.cloud(1)], [0, 1, 1])
        XCTAssertEqual(PixelTurn.stockRise(0), Tokens.Turn.stockRise)
        XCTAssertEqual(PixelTurn.stockRise(1), 0)
        XCTAssertEqual(PixelTurn.stock(1), 1)
        // 沒有在換頁的時候給無限大或不是數字：就是換好的樣子
        for past in [Double.infinity, .nan] {
            XCTAssertEqual(PixelTurn.sun(past), 1)
            XCTAssertEqual(PixelTurn.rest(past), 1)
            XCTAssertEqual(PixelTurn.stockRise(past), 0)
        }
        var before = 0.0
        for past in KneelSample.ticks(to: 1.3, from: 0) {
            let now = PixelTurn.sun(past)
            XCTAssertGreaterThanOrEqual(now, before)
            XCTAssertLessThan(now - before, 0.03)
            before = now
        }
    }
}
