@testable import Douzhang
import XCTest

/// 手感層的算法：剛開始嗎、最後一段脈動、拖著番茄跟多少、放開算不算收下。
final class HeftTests: XCTestCase {
    private let base = Moment.local(2026, 12, 20, 9)
    private let minute = Moment.minute
    private let second = Params.msPerSecond
    private let beat = PulseRule(windowMs: 60000, share: 0.2, period: 2, depth: 0.04)
    private let weight = PullRule(
        follow: 0.8,
        side: 40,
        lift: 20,
        pass: 120,
        flickFrom: 0.5,
        flick: 200
    )

    private func focus(minutes: Double) -> FocusRun {
        FocusRun(typeId: "t1", len: minutes, startedAt: base, endAt: base + minutes * minute)
    }

    // MARK: 番茄落桌

    func test剛按開始才算剛開始過了那一小段就不算() {
        let run = focus(minutes: 25)
        XCTAssertTrue(Heft.justStarted(run, now: base, windowMs: 1500))
        XCTAssertTrue(Heft.justStarted(run, now: base + 1000, windowMs: 1500))
        XCTAssertFalse(Heft.justStarted(run, now: base + 1500, windowMs: 1500))
        XCTAssertFalse(Heft.justStarted(run, now: base + 10 * minute, windowMs: 1500))
    }

    func test再做一下的那段不算剛開始() {
        var run = focus(minutes: 25)
        run.flowed = true
        XCTAssertFalse(Heft.justStarted(run, now: base, windowMs: 1500))
    }

    // MARK: 最後一段脈動

    func test只有最後一分鐘脈動到點之後不動() {
        let run = focus(minutes: 25)
        XCTAssertFalse(Heft.pulses(run, now: base, rule: beat))
        XCTAssertFalse(Heft.pulses(run, now: base + 24 * minute - second, rule: beat))
        XCTAssertTrue(Heft.pulses(run, now: base + 24 * minute, rule: beat))
        XCTAssertTrue(Heft.pulses(run, now: base + 25 * minute - second, rule: beat))
        XCTAssertFalse(Heft.pulses(run, now: base + 25 * minute, rule: beat))
        XCTAssertFalse(Heft.pulses(run, now: base + 26 * minute, rule: beat))
    }

    func test短的顆只有最後兩成脈動() {
        let run = focus(minutes: 1)
        XCTAssertEqual(Heft.pulseWindow(run, rule: beat), 12 * second, accuracy: 1e-6)
        XCTAssertFalse(Heft.pulses(run, now: base + 30 * second, rule: beat))
        XCTAssertTrue(Heft.pulses(run, now: base + 50 * second, rule: beat))
    }

    func test脈動從零開始半拍最大一拍回到零不超過上限() {
        let run = focus(minutes: 25)
        let from = base + 24 * minute
        XCTAssertEqual(Heft.pulse(run, now: from, rule: beat), 0, accuracy: 1e-9)
        XCTAssertEqual(Heft.pulse(run, now: from + second, rule: beat), 0.04, accuracy: 1e-9)
        XCTAssertEqual(Heft.pulse(run, now: from + 2 * second, rule: beat), 0, accuracy: 1e-9)
        for step in 0 ..< 120 {
            let size = Heft.pulse(run, now: from + Double(step) * second / 2, rule: beat)
            XCTAssertGreaterThanOrEqual(size, 0)
            XCTAssertLessThanOrEqual(size, 0.04 + 1e-9)
        }
    }

    func test不在那一段就不脈動() {
        let run = focus(minutes: 25)
        XCTAssertEqual(Heft.pulse(run, now: base + 10 * minute, rule: beat), 0)
        XCTAssertEqual(Heft.pulse(run, now: base + 30 * minute, rule: beat), 0)
    }

    // MARK: 拖著番茄

    func test往下跟八成() {
        let moved = Heft.pull(x: 0, y: 100, rule: weight)
        XCTAssertEqual(moved.x, 0)
        XCTAssertEqual(moved.y, 80, accuracy: 1e-9)
    }

    func test往上與左右越拉越緊拉再遠也到不了上限() {
        let near = Heft.pull(x: 20, y: -10, rule: weight)
        let far = Heft.pull(x: 2000, y: -2000, rule: weight)
        XCTAssertGreaterThan(near.x, 0)
        XCTAssertLessThan(near.x, 20)
        XCTAssertLessThan(near.y, 0)
        XCTAssertGreaterThan(far.x, near.x)
        XCTAssertLessThan(far.x, 40)
        XCTAssertGreaterThan(far.y, -20)
        let left = Heft.pull(x: -20, y: 0, rule: weight)
        XCTAssertEqual(left.x, -near.x, accuracy: 1e-9)
    }

    func test拉過門檻放開就收下沒過不收() {
        XCTAssertTrue(Heft.letsGo(pulled: 120, predicted: 120, rule: weight))
        XCTAssertTrue(Heft.letsGo(pulled: 300, predicted: 0, rule: weight))
        XCTAssertFalse(Heft.letsGo(pulled: 119, predicted: 119, rule: weight))
        XCTAssertFalse(Heft.letsGo(pulled: 0, predicted: 0, rule: weight))
    }

    func test拉了一半再往下甩也收下只是輕輕一撥不收() {
        XCTAssertTrue(Heft.letsGo(pulled: 60, predicted: 200, rule: weight))
        XCTAssertFalse(Heft.letsGo(pulled: 60, predicted: 199, rule: weight))
        XCTAssertFalse(Heft.letsGo(pulled: 59, predicted: 900, rule: weight))
        // 往上甩不算
        XCTAssertFalse(Heft.letsGo(pulled: -10, predicted: -400, rule: weight))
    }

    func test拉了幾成夾在零到一() {
        XCTAssertEqual(Heft.progress(pulled: -30, rule: weight), 0)
        XCTAssertEqual(Heft.progress(pulled: 60, rule: weight), 0.5, accuracy: 1e-9)
        XCTAssertEqual(Heft.progress(pulled: 500, rule: weight), 1)
    }

    // MARK: 一張紙條

    func test記了幾筆是念頭加有人找沒在跑是零() {
        var run = focus(minutes: 25)
        XCTAssertEqual(Heft.jotted(run), 0)
        run.notes = ["查一下", ""]
        run.pings = [""]
        XCTAssertEqual(Heft.jotted(run), 3)
        XCTAssertEqual(Heft.jotted(nil), 0)
    }

    // MARK: 放手的那顆

    @MainActor
    func test放手的那顆只拿得到一次() {
        let toss = Toss(
            frame: CGRect(x: 120, y: 300, width: 160, height: 54),
            speed: 600,
            token: BellToken(text: "+25", tint: TagTint(color: .red)),
            heldAt: 100
        )
        FeelCues.shared.hold(toss)
        XCTAssertNotNil(FeelCues.shared.take(now: 100.5))
        XCTAssertNil(FeelCues.shared.take(now: 100.5))
    }
}
