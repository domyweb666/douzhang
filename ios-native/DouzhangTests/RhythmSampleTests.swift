@testable import Douzhang
import XCTest

/// 番茄工作法頁最上面那張示意圖畫什麼（12-15，比較稿 B 番茄串）：
/// 數字要跟真的會休的分鐘一樣，三種休息各畫各的。
final class RhythmSampleTests: XCTestCase {
    private func settings(_ mode: RestMode) -> AppSettings {
        var made = Store.blank().settings
        made.restMode = mode
        made.restShort = .auto
        made.restLongEvery = 4
        made.restLongMinutes = 15
        return made
    }

    private func rests(_ steps: [RhythmStep]) -> [RhythmGap] {
        steps.map(\.after)
    }

    func test照我設的畫完整一輪最後一顆後面是長休息() {
        let steps = RhythmSample.steps(settings(.auto), len: 25)
        XCTAssertEqual(steps.map(\.focus), [25, 25, 25, 25])
        let short = RhythmGap.rest(minutes: 5, long: false)
        XCTAssertEqual(rests(steps), [short, short, short, .rest(minutes: 15, long: true)])
    }

    func test照我設的短休息固定三分每五顆長休息() {
        var made = settings(.auto)
        made.restShort = .minutes(3)
        made.restLongEvery = 5
        made.restLongMinutes = 20
        let steps = RhythmSample.steps(made, len: 50)
        XCTAssertEqual(steps.count, 5)
        XCTAssertEqual(steps.first?.after, .rest(minutes: 3, long: false))
        XCTAssertEqual(steps.last?.after, .rest(minutes: 20, long: true))
    }

    func test短休息跟著長度時五十分的休十分() {
        let steps = RhythmSample.steps(settings(.auto), len: 50)
        XCTAssertEqual(steps.first?.after, .rest(minutes: 10, long: false))
    }

    func test長休息關著畫三顆都是短休息() {
        var made = settings(.auto)
        made.restLongEvery = 0
        let steps = RhythmSample.steps(made, len: 25)
        let short = RhythmGap.rest(minutes: 5, long: false)
        XCTAssertEqual(rests(steps), [short, short, short])
    }

    func test智能計時三顆長短不一最後那次做滿一百分多休() {
        let steps = RhythmSample.steps(settings(.smart), len: 30)
        XCTAssertEqual(steps.map(\.focus), [25, 50, 25])
        XCTAssertEqual(rests(steps), [
            .rest(minutes: 5, long: false),
            .rest(minutes: 10, long: false),
            .rest(minutes: 15, long: true),
        ])
    }

    func test不計時番茄中間是按開始最後一顆後面不畫() {
        let steps = RhythmSample.steps(settings(.own), len: 30)
        XCTAssertEqual(steps.map(\.focus), [30, 30, 30])
        XCTAssertEqual(rests(steps), [.open, .open, .end])
    }

    func test番茄大小跟分鐘走最短那顆是原本的大小() {
        let base = Tokens.RhythmChain.tomato
        XCTAssertEqual(Tokens.RhythmChain.size(minutes: 25, shortest: 25, compact: false), base)
        let big = Tokens.RhythmChain.size(minutes: 50, shortest: 25, compact: false)
        XCTAssertEqual(big, base * 1.4, accuracy: 0.01)
        let small = Tokens.RhythmChain.size(minutes: 25, shortest: 25, compact: true)
        XCTAssertEqual(small, Tokens.RhythmChain.tomatoCompact)
    }

    func test讀屏念的一句() {
        let own = RhythmSample.steps(settings(.own), len: 25)
        XCTAssertTrue(Words.rhythmSampleA11y(own).hasPrefix("示意圖：做 25 分，休息不倒數"))
        let auto = RhythmSample.steps(settings(.auto), len: 25)
        XCTAssertTrue(Words.rhythmSampleA11y(auto).hasSuffix("做 25 分長休息 15 分"))
        XCTAssertEqual(Words.rhythmSampleRest(5, long: false, compact: false), "休 5")
        XCTAssertEqual(Words.rhythmSampleRest(15, long: true, compact: false), "長休 15")
        XCTAssertEqual(Words.rhythmSampleRest(15, long: true, compact: true), "15")
    }
}
