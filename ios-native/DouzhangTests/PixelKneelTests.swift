@testable import Douzhang
import XCTest

private let art = Tokens.Kneel.self

/// 測試共用的：原型的場景（150 格寬、地平線在第 159 格），與一堆不一樣的收下時刻。
enum KneelSample {
    static let frame = 1.0 / 60
    /// 收下的時刻：開機起算的小數字與真的時鐘那麼大的數字都要
    static let starts: [Double] = early + late
    /// 分開寫、標好型別：合成一行編譯器算不出來（macOS 第一輪紅在這裡）
    private static let early: [Double] = (0 ..< 40).map { (turn: Int) -> Double in
        1000 + Double(turn) * 7.3
    }

    private static let late: [Double] = (0 ..< 40).map { (turn: Int) -> Double in
        800_000_000 + Double(turn) * 11.7
    }

    static func cue(
        folk: Int,
        amount: Int = 50,
        start: Double = 1000,
        cols: Int = 150,
        tapped: Bool = true
    ) -> PixelKneelCue {
        PixelKneelCue(
            start: start,
            folk: folk,
            amount: amount,
            cols: cols,
            rows: 272,
            horizon: 159,
            from: 98,
            speed: tapped ? 0 : 150,
            tapped: tapped,
            cellar: 18
        )
    }

    /// 演出從頭到尾每 1/60 秒一格
    static func ticks(to end: Double, from start: Double = -0.5) -> [Double] {
        Array(stride(from: start, through: end, by: frame))
    }

    /// 一格最多走橫的 1%：原型 150 格寬就是一格半。跑步是每格 0.87 格
    static func most(cols: Int) -> Double {
        Double(cols) * 0.01
    }

    /// 站著 8 格寬、最寬的 14 格寬，兩種都要整張在畫面裡
    static func fits(_ gait: PixelGait, cols: Int) -> Bool {
        [art.body, art.widest].allSatisfy { width in
            let left = gait.left(width: width, cols: cols)
            return left >= 0 && left + width <= cols
        }
    }
}

/// 收下物資後全村跪拜：位子、跑過來、三拜、走回去。
final class PixelKneelTests: XCTestCase {
    func test同一個時刻算兩次一樣重排一次也一樣() {
        for folk in [0, 1, 3, 8] {
            let plan = PixelKneelPlan(KneelSample.cue(folk: folk))
            let again = PixelKneelPlan(KneelSample.cue(folk: folk))
            XCTAssertEqual(plan, again)
            for past in KneelSample.ticks(to: 12) {
                for index in 0 ..< folk {
                    XCTAssertEqual(plan.gait(index, at: past), again.gait(index, at: past))
                }
                XCTAssertEqual(plan.parcels(at: past), again.parcels(at: past))
                XCTAssertEqual(plan.light(at: past), again.light(at: past))
            }
        }
    }

    func test任何相鄰兩格都不瞬移() {
        for (turn, start) in KneelSample.starts.enumerated() {
            let folk = [1, 2, 3, 5, 7, 8][turn % 6]
            let amount = [50, 0, 25, 3][turn % 4]
            let cols = [150, 120, 250][turn % 3]
            let cue = KneelSample.cue(folk: folk, amount: amount, start: start, cols: cols)
            let plan = PixelKneelPlan(cue)
            let most = KneelSample.most(cols: cols)
            for index in 0 ..< folk {
                var before = plan.gait(index, at: -0.5).col
                for past in KneelSample.ticks(to: plan.ends + 3) {
                    let here = plan.gait(index, at: past).col
                    XCTAssertLessThanOrEqual(abs(here - before), most, "\(turn) \(index) \(past)")
                    before = here
                }
            }
        }
    }

    func test跑過去到起身之前左右不互相穿過() {
        for (turn, start) in KneelSample.starts.enumerated() {
            let folk = 2 + turn % 7
            let plan = PixelKneelPlan(KneelSample.cue(folk: folk, start: start))
            let order = (0 ..< folk).sorted {
                plan.gait($0, at: 0).col < plan.gait($1, at: 0).col
            }
            let end = plan.seats.map(\.quits).min() ?? 0
            for past in KneelSample.ticks(to: end, from: 0) {
                let cols = order.map { plan.gait($0, at: past).col }
                for (left, right) in zip(cols, cols.dropFirst()) {
                    XCTAssertLessThanOrEqual(left, right + 1e-9, "\(turn) \(past)")
                }
            }
        }
    }

    func test一個人到八個人整張圖都不出畫面() {
        for (turn, start) in KneelSample.starts.enumerated() {
            let cols = [120, 150, 187, 250][turn % 4]
            for folk in [1, 8] {
                let plan = PixelKneelPlan(KneelSample.cue(folk: folk, start: start, cols: cols))
                for past in stride(from: -1.0, through: plan.ends + 1, by: 0.05) {
                    for index in 0 ..< folk {
                        let gait = plan.gait(index, at: past)
                        XCTAssertTrue(KneelSample.fits(gait, cols: cols), "\(turn) \(past)")
                        XCTAssertGreaterThanOrEqual(gait.col, 0)
                        XCTAssertLessThanOrEqual(gait.col, Double(cols - art.body))
                    }
                }
            }
        }
    }

    func test原型那個寬度八個人的位子跟原型一樣() {
        let left = (0 ..< 4).map { PixelKneelPlan.seat($0, half: 4, count: 8, cols: 150) }
        let right = (4 ..< 8).map { PixelKneelPlan.seat($0, half: 4, count: 8, cols: 150) }
        XCTAssertEqual(left, [12, 26, 40, 54])
        XCTAssertEqual(right, [88, 102, 116, 130])
        // 最窄的 120 格：擠近一點，還是每個人都分得開
        let tight = (0 ..< 8).map { PixelKneelPlan.seat($0, half: 4, count: 8, cols: 120) }
        for (near, far) in zip(tight, tight.dropFirst()) {
            XCTAssertGreaterThanOrEqual(far - near, Double(art.body))
        }
    }

    func test走回去之後跟平常走路一模一樣() {
        for start in KneelSample.starts {
            let plan = PixelKneelPlan(KneelSample.cue(folk: 8, start: start))
            XCTAssertLessThan(plan.ends, plan.rises + 40)
            for index in 0 ..< 8 {
                for past in [plan.ends + 0.01, plan.ends + 1, plan.ends + 60] {
                    let usual = PixelStroll.gait(index, time: start + past, cols: 150)
                    XCTAssertEqual(plan.gait(index, at: past), usual)
                }
                // 鈴響最後一格跟收下第一格在同一個地方
                let waiting = PixelStroll.cheer(index, time: start, cols: 150).col
                XCTAssertEqual(plan.gait(index, at: 0).col, waiting, accuracy: 1e-6)
            }
        }
    }

    func test有物資拜三次領完了只拜一次最後一次停最久() {
        for (amount, bows) in [(50, 3), (1, 3), (0, 1)] {
            let plan = PixelKneelPlan(KneelSample.cue(folk: 1, amount: amount))
            XCTAssertEqual(plan.bows, bows)
            XCTAssertEqual(plan.downs.count, bows)
            XCTAssertEqual(plan.downs.last, plan.lastDown)
            var downs: [Double] = []
            var before = PixelMove.front
            for past in KneelSample.ticks(to: plan.rises, from: 0) {
                let move = plan.gait(0, at: past).move
                if move == .down {
                    if before != .down {
                        downs.append(0)
                    }
                    downs[downs.count - 1] += KneelSample.frame
                }
                before = move
            }
            XCTAssertEqual(downs.count, bows, "\(amount)")
            XCTAssertEqual(downs.last ?? 0, art.downLast, accuracy: 0.05)
        }
    }

    func test再晚到也趕得上最後一拜() {
        for (turn, start) in KneelSample.starts.enumerated() {
            let cue = KneelSample.cue(folk: 8, amount: turn % 2 * 50, start: start)
            let plan = PixelKneelPlan(cue)
            for index in 0 ..< 8 {
                let past = plan.lastDown + plan.seats[index].lag + 0.1
                XCTAssertEqual(plan.gait(index, at: past).move, .down, "\(turn) \(index)")
            }
        }
    }

    func test跪著的時候都朝中間() {
        let plan = PixelKneelPlan(KneelSample.cue(folk: 8))
        for index in 0 ..< 8 {
            let gait = plan.gait(index, at: plan.lastDown + 0.3)
            XCTAssertEqual(gait.isLeft, gait.col > 75)
        }
    }

    func test節奏跟原型的一樣() {
        // 農耕三個人、五十份、按鈕收下：原型三拜大約 1.9 到 7.1 秒
        let plan = PixelKneelPlan(KneelSample.cue(folk: 3))
        XCTAssertEqual(plan.drop.burst, 0.4, accuracy: 0.1)
        XCTAssertEqual(plan.drop.parcels.count, 5)
        XCTAssertLessThan(plan.drop.full, 1.5)
        XCTAssertEqual(plan.rises - plan.begins, 5.15, accuracy: 0.001)
    }
}

/// 跪拜那一場的例外：提早收掉、等一下要講話、減少動態、壞掉的數字。
final class PixelKneelOddTests: XCTestCase {
    func test中途又開始計時從當下的位置走回去() {
        for cut in [0.1, 0.9, 1.6, 4, 7.4, 9] {
            var plan = PixelKneelPlan(KneelSample.cue(folk: 8))
            let whole = plan
            plan.cut = cut
            XCTAssertLessThanOrEqual(plan.ends, whole.ends + 1e-9, "\(cut)")
            XCTAssertEqual(plan.got(at: cut), 50)
            XCTAssertEqual(plan.light(at: cut + art.cutFade), 0, accuracy: 1e-9)
            XCTAssertEqual(plan.parcels(at: plan.ends), [])
            for index in 0 ..< 8 {
                var before = whole.gait(index, at: cut).col
                for past in KneelSample.ticks(to: plan.ends + 1, from: cut) {
                    let here = plan.gait(index, at: past)
                    let most = KneelSample.most(cols: 150)
                    XCTAssertLessThanOrEqual(abs(here.col - before), most, "\(cut) \(past)")
                    before = here.col
                }
                let usual = PixelStroll.gait(index, time: 1000 + plan.ends + 1, cols: 150)
                XCTAssertEqual(plan.gait(index, at: plan.ends + 1), usual)
            }
        }
    }

    func test等一下要講話的那個拜完走到講話的地方站著() {
        var cue = KneelSample.cue(folk: 1)
        cue.asker = 42.6
        let plan = PixelKneelPlan(cue)
        for past in [plan.ends + 0.01, plan.ends + 30] {
            XCTAssertEqual(plan.gait(0, at: past), PixelGait(col: 42.6, move: .front))
        }
    }

    func test減少動態原地跪著低頭一秒() {
        let cue = KneelSample.cue(folk: 8)
        for index in 0 ..< 8 {
            let home = PixelStroll.col(index, time: cue.start, cols: 150)
            for past in stride(from: 0.0, to: art.stillTime, by: 0.05) {
                let gait = PixelKneelPlan.still(index, at: past, cue: cue)
                XCTAssertEqual(gait.move, .lean)
                XCTAssertEqual(gait.col, home)
                XCTAssertEqual(gait.lift, 0)
                XCTAssertTrue(KneelSample.fits(gait, cols: 150))
            }
            let after = PixelKneelPlan.still(index, at: art.stillTime, cue: cue)
            XCTAssertEqual(after, PixelGait(col: home, move: .front))
        }
    }

    func test壞掉的數字也有定義() {
        var cue = KneelSample.cue(folk: 3)
        cue.start = .nan
        cue.from = .nan
        cue.speed = .infinity
        cue.cellar = .nan
        cue.asker = .nan
        let plan = PixelKneelPlan(cue)
        XCTAssertTrue(plan.ends.isFinite)
        XCTAssertTrue(plan.gait(0, at: 2).col.isFinite)
        XCTAssertEqual(plan.gait(0, at: .nan), PixelGait(col: 0, move: .front))
        XCTAssertEqual(plan.parcels(at: .nan), [])
        XCTAssertEqual(plan.light(at: .nan), 0)
        // 沒有這個人：照平常走，不當掉
        XCTAssertEqual(plan.gait(9, at: 1), PixelStroll.gait(9, time: 1, cols: 150))

        let empty = PixelKneelPlan(PixelKneelCue(
            start: 0, folk: -2, amount: -5, cols: 0, rows: 0, horizon: 0, from: 0
        ))
        XCTAssertEqual(empty.seats, [])
        XCTAssertTrue(empty.ends.isFinite)
        let crowd = PixelKneelPlan(KneelSample.cue(folk: 99, amount: .max))
        XCTAssertEqual(crowd.seats.count, TribeRule.folkMax)
        XCTAssertEqual(crowd.drop.parcels.count, art.parcelMost)
        for cols in [0, 1, 7, 8, 14] {
            let thin = PixelKneelPlan(KneelSample.cue(folk: 8, cols: cols))
            for index in 0 ..< 8 {
                XCTAssertEqual(thin.gait(index, at: 5).left(width: 14, cols: cols), 0)
            }
        }
    }
}
