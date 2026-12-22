@testable import Douzhang
import XCTest

private let art = Tokens.TribeArt.self

/// 兩組測試共用的：時間都是傳進去的數字，崇拜從 start 那一刻開始。
private enum FolkSample {
    static let start = 1000.0
    /// 剛走到、開始拜的那一刻（多一點點：浮點數相減會差一點，剛好踩在交界上不準）
    static let arrived = art.riteGather + 0.01

    static func rite(full: Bool, target: Double = 0.5, hold: Bool = false) -> PixelRite {
        PixelRite(
            worship: PixelWorship(plot: 8, full: full, seq: 1, hold: hold),
            start: start,
            target: target
        )
    }

    /// 六個村民裡的第幾個，崇拜開始之後過了幾秒
    static func stance(
        _ index: Int,
        of count: Int = 6,
        after past: Double,
        rite: PixelRite?,
        still: Bool = false
    ) -> PixelStance {
        PixelFolk.stance(index: index, count: count, time: start + past, rite: rite, still: still)
    }

    static func lights(after past: Double, rite: PixelRite?, still: Bool = false) -> [Int] {
        PixelFolk.sparks(time: start + past, rite: rite, still: still)
    }

    /// 拜的那一段切成很多小格，每一格的中間取一次
    static func bowTimes() -> [Double] {
        let steps = 240
        return (0 ..< steps).map { step in
            art.riteGather + art.riteTime * (Double(step) + 0.5) / Double(steps)
        }
    }
}

/// 村民平常怎麼走。
final class PixelFolkTests: XCTestCase {
    func test走到哪永遠在畫面裡同樣的時刻同樣的位置() {
        for index in 0 ..< 6 {
            for tick in 0 ..< 2000 {
                let time = Double(tick) * art.walkBeat
                let share = PixelFolk.walk(index: index, time: time)
                XCTAssertGreaterThanOrEqual(share, 0)
                XCTAssertLessThanOrEqual(share, 1)
                XCTAssertEqual(share, PixelFolk.walk(index: index, time: time))
            }
        }
        XCTAssertEqual(PixelFolk.walk(index: 0, time: .nan), 0)
        XCTAssertEqual(PixelFolk.walk(index: 0, time: .infinity), 0)
    }

    func test兩個村民不會一直在同一個位置而且真的會走() {
        var apart = 0
        var moved = 0
        for tick in 0 ..< 500 {
            let time = Double(tick) * art.walkBeat
            let first = PixelFolk.walk(index: 0, time: time)
            let second = PixelFolk.walk(index: 1, time: time)
            if abs(first - second) > 0.05 {
                apart += 1
            }
            if abs(first - PixelFolk.walk(index: 0, time: time + art.walkBeat)) > 0 {
                moved += 1
            }
        }
        XCTAssertGreaterThan(apart, 250)
        XCTAssertGreaterThan(moved, 450)
    }

    func test一拍走不到三格不會用跳的() {
        // 手機上村民能走的範圍大約 112 格
        let cells = 112.0
        for index in 0 ..< 6 {
            for tick in 0 ..< 1000 {
                let time = Double(tick) * art.walkBeat
                let here = PixelFolk.walk(index: index, time: time)
                let next = PixelFolk.walk(index: index, time: time + art.walkBeat)
                XCTAssertLessThan(abs(next - here) * cells, 3, "\(index) \(tick)")
            }
        }
    }

    func test沒有崇拜就是走路() {
        for index in 0 ..< 6 {
            let roam = FolkSample.stance(index, after: 0.7, rite: nil)
            XCTAssertEqual(roam.pose, .walk)
            XCTAssertEqual(roam.share, PixelFolk.walk(index: index, time: FolkSample.start + 0.7))
        }
        XCTAssertEqual(FolkSample.lights(after: 0, rite: nil), [])
    }
}

/// 給物資之後村民朝那塊地拜：誰拜、怎麼走過去、拜幾下、減少動態與截圖定格。
final class PixelRiteTests: XCTestCase {
    private let start = FolkSample.start

    func test蓋好了全部拜只送一部分最近的兩個拜() {
        let full = FolkSample.rite(full: true)
        XCTAssertEqual(PixelFolk.joins(count: 6, rite: full), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(PixelFolk.joins(count: 1, rite: full), [0])
        XCTAssertEqual(PixelFolk.joins(count: 1, rite: FolkSample.rite(full: false)), [0])
        XCTAssertEqual(PixelFolk.joins(count: 0, rite: full), [])
        for target in [0.0, 0.3, 0.5, 0.9] {
            let partial = FolkSample.rite(full: false, target: target)
            let few = PixelFolk.joins(count: 6, rite: partial)
            XCTAssertEqual(few.count, art.riteFew, "\(target)")
            XCTAssertEqual(few, few.sorted(), "\(target)")
            let gaps = (0 ..< 6).map { abs(PixelFolk.walk(index: $0, time: start) - target) }
            let farthest = few.map { gaps[$0] }.max() ?? 0
            for other in 0 ..< 6 where !few.contains(other) {
                XCTAssertGreaterThanOrEqual(gaps[other], farthest, "\(target) \(other)")
            }
        }
    }

    func test拜的那一段從舉手開始彎腰三次沒參加的照常走() {
        let partial = FolkSample.rite(full: false)
        let joined = PixelFolk.joins(count: 6, rite: partial)
        for index in 0 ..< 6 {
            let poses = FolkSample.bowTimes().map {
                FolkSample.stance(index, after: $0, rite: partial).pose
            }
            guard joined.contains(index) else {
                XCTAssertEqual(Set(poses), [.walk], "\(index)")
                continue
            }
            XCTAssertEqual(poses.first, .raise, "\(index)")
            XCTAssertEqual(poses.last, .bow, "\(index)")
            XCTAssertFalse(poses.contains(.walk), "\(index)")
            var bows = 0
            for (before, after) in zip(poses, poses.dropFirst()) where before != after {
                bows += after == .bow ? 1 : 0
            }
            XCTAssertEqual(bows, art.riteBows, "\(index)")
        }
    }

    func test走過去之後排在那塊地下面不疊在一起() {
        let full = FolkSample.rite(full: true, target: 0.4)
        let arrived = FolkSample.arrived
        let shares = (0 ..< 6).map { FolkSample.stance($0, after: arrived, rite: full).share }
        let reach = art.riteGap * 2.5 + 0.0001
        for share in shares {
            XCTAssertLessThanOrEqual(abs(share - 0.4), reach)
        }
        let sorted = shares.sorted()
        for (left, right) in zip(sorted, sorted.dropFirst()) {
            XCTAssertEqual(right - left, art.riteGap, accuracy: 0.0001)
        }
        // 只有一個人：就站在正下方
        let alone = FolkSample.stance(0, of: 1, after: arrived, rite: full)
        XCTAssertEqual(alone.share, 0.4, accuracy: 0.0001)
        XCTAssertEqual(alone.pose, .raise)
        // 那塊地在最邊邊：整排往裡面挪，沒有人走出畫面
        let edge = FolkSample.rite(full: true, target: 0)
        let atEdge = (0 ..< 6).map { FolkSample.stance($0, after: arrived, rite: edge).share }
        XCTAssertEqual(atEdge.min() ?? -1, 0, accuracy: 0.0001)
        XCTAssertEqual(Set(atEdge.map { Int(($0 / art.riteGap).rounded()) }).count, 6)
    }

    func test村民到上限全部一起拜也排得進畫面() {
        let most = TribeRule.folkMax
        XCTAssertLessThan(art.riteGap * Double(most - 1), 1)
        for target in [0.0, 0.5, 1.0] {
            let full = FolkSample.rite(full: true, target: target)
            let shares = (0 ..< most).map {
                FolkSample.stance($0, of: most, after: FolkSample.arrived, rite: full).share
            }
            let sorted = shares.sorted()
            XCTAssertGreaterThanOrEqual(sorted.first ?? -1, 0, "\(target)")
            XCTAssertLessThanOrEqual(sorted.last ?? 2, 1, "\(target)")
            for (left, right) in zip(sorted, sorted.dropFirst()) {
                XCTAssertEqual(right - left, art.riteGap, accuracy: 0.0001, "\(target)")
            }
        }
    }

    func test走過去是滑的播完回到本來該在的地方() {
        let full = FolkSample.rite(full: true, target: 0.4)
        let length = PixelFolk.length(still: false)
        XCTAssertEqual(length, art.riteGather * 2 + art.riteTime, accuracy: 0.0001)
        for index in 0 ..< 6 {
            let from = PixelFolk.walk(index: index, time: start)
            let spot = FolkSample.stance(index, after: FolkSample.arrived, rite: full).share
            let begin = FolkSample.stance(index, after: 0, rite: full)
            XCTAssertEqual(begin.share, from, accuracy: 0.0001)
            XCTAssertEqual(begin.pose, .walk)
            let half = FolkSample.stance(index, after: art.riteGather / 2, rite: full)
            XCTAssertEqual(half.share, (from + spot) / 2, accuracy: 0.0001)
            XCTAssertEqual(half.pose, .walk)
            let leaving = FolkSample.stance(index, after: length - art.riteGather / 2, rite: full)
            XCTAssertEqual(leaving.pose, .walk)
            for past in [length + 0.001, length + 0.01, length + 60] {
                let after = FolkSample.stance(index, after: past, rite: full)
                XCTAssertEqual(after.pose, .walk)
                XCTAssertEqual(after.share, PixelFolk.walk(index: index, time: start + past))
            }
            // 走回去的最後一刻跟接下來走路的位置接得上
            let last = FolkSample.stance(index, after: length - 0.001, rite: full).share
            let free = PixelFolk.walk(index: index, time: start + length)
            XCTAssertEqual(last, free, accuracy: 0.01)
        }
    }

    func test減少動態不走位不彎腰原地舉手一下() {
        let full = FolkSample.rite(full: true)
        XCTAssertEqual(PixelFolk.length(still: true), art.riteStill)
        for index in 0 ..< 6 {
            for past in stride(from: 0.0, to: art.riteStill, by: 0.05) {
                let now = FolkSample.stance(index, after: past, rite: full, still: true)
                XCTAssertEqual(now.pose, .raise, "\(index) \(past)")
                XCTAssertEqual(now.share, PixelFolk.walk(index: index, time: start + past))
            }
            let late = art.riteStill + 0.01
            let after = FolkSample.stance(index, after: late, rite: full, still: true)
            XCTAssertEqual(after.pose, .walk)
        }
        // 只送一部分：沒參加的不舉手
        let partial = FolkSample.rite(full: false)
        let joined = PixelFolk.joins(count: 6, rite: partial)
        for index in 0 ..< 6 {
            let pose = FolkSample.stance(index, after: 0.2, rite: partial, still: true).pose
            XCTAssertEqual(pose, joined.contains(index) ? .raise : .walk, "\(index)")
        }
    }

    func test定格過再久都是舉手() {
        let held = FolkSample.rite(full: true, hold: true)
        let rest = Array(repeating: 0, count: art.sparkCount)
        for past in [0, 0.5, 3, 600, 86400] {
            for index in 0 ..< 6 {
                XCTAssertEqual(FolkSample.stance(index, after: past, rite: held).pose, .raise)
                let calm = FolkSample.stance(index, after: past, rite: held, still: true)
                XCTAssertEqual(calm.pose, .raise)
            }
            XCTAssertEqual(FolkSample.lights(after: past, rite: held), rest)
            XCTAssertEqual(FolkSample.lights(after: past, rite: held, still: true), rest)
        }
        // 定格時站的位置不跟著時間跑
        let early = FolkSample.stance(2, after: 1, rite: held).share
        XCTAssertEqual(FolkSample.stance(2, after: 500, rite: held).share, early)
    }

    func test光點拜的時候才有越飄越高播完就沒了() {
        let full = FolkSample.rite(full: true)
        let length = PixelFolk.length(still: false)
        XCTAssertEqual(FolkSample.lights(after: art.riteGather / 2, rite: full), [])
        var before = Array(repeating: 0, count: art.sparkCount)
        for past in FolkSample.bowTimes() {
            let now = FolkSample.lights(after: past, rite: full)
            XCTAssertEqual(now.count, art.sparkCount)
            for (old, new) in zip(before, now) {
                XCTAssertGreaterThanOrEqual(new, old)
                XCTAssertLessThanOrEqual(new, art.sparkRise)
            }
            before = now
        }
        XCTAssertGreaterThan(before.min() ?? 0, 0)
        XCTAssertEqual(before.max(), art.sparkRise - 1)
        XCTAssertEqual(FolkSample.lights(after: length, rite: full), [])
        XCTAssertEqual(FolkSample.lights(after: length - art.riteGather / 2, rite: full), [])
    }

    func test減少動態的光點不動() {
        let full = FolkSample.rite(full: true)
        let rest = Array(repeating: 0, count: art.sparkCount)
        XCTAssertEqual(FolkSample.lights(after: 0, rite: full, still: true), rest)
        XCTAssertEqual(FolkSample.lights(after: art.riteStill / 2, rite: full, still: true), rest)
        XCTAssertEqual(FolkSample.lights(after: art.riteStill + 0.01, rite: full, still: true), [])
        XCTAssertEqual(FolkSample.lights(after: -1, rite: full, still: true), [])
    }
}
