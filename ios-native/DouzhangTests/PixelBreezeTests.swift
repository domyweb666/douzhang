@testable import Douzhang
import XCTest

private let art = Tokens.Breeze.self

/// 雲與樹梢（動畫第 3 批）：一次只動一格、不飄到數字後面、同時最多一棵樹在晃、畫得少。
final class PixelBreezeTests: XCTestCase {
    /// 真的時刻差不多這麼大（從 2001 年算的秒數）
    private let now = 820_000_000.0

    func test首頁的雲從原位左右來回一次一格() {
        XCTAssertEqual(PixelBreeze.cloudSway(0), 0)
        var seen: Set<Int> = []
        for step in -200 ..< 200 {
            let here = PixelBreeze.cloudSway(step)
            XCTAssertEqual(abs(PixelBreeze.cloudSway(step + 1) - here), 1, "\(step)")
            seen.insert(here)
        }
        XCTAssertEqual(seen.min(), -art.cloudLeft)
        XCTAssertEqual(seen.max(), art.cloudRight)
    }

    func test整頁部落的雲往右飄整朵出去才從左邊進來() {
        XCTAssertEqual(PixelBreeze.cloudDrift(0, home: 14, width: 16, cols: 131), 14)
        for step in 0 ..< 600 {
            let here = PixelBreeze.cloudDrift(step, home: 14, width: 16, cols: 131)
            let next = PixelBreeze.cloudDrift(step + 1, home: 14, width: 16, cols: 131)
            if next == here + 1 {
                continue
            }
            XCTAssertEqual(here, 130)
            XCTAssertEqual(next, -16)
        }
    }

    func test雲只在換格的那一刻要重畫() throws {
        var time = now + 0.7
        for _ in 0 ..< 200 {
            let next = try XCTUnwrap(PixelBreeze.nextCloud(after: time))
            XCTAssertGreaterThan(next, time)
            XCTAssertLessThanOrEqual(next - time, art.cloudBeat + 0.01)
            XCTAssertEqual(PixelBreeze.cloudStep(next), PixelBreeze.cloudStep(time) + 1)
            time = next
        }
        for broken in [Double.nan, .infinity, -.infinity] {
            XCTAssertEqual(PixelBreeze.cloudStep(broken), 0)
            XCTAssertNil(PixelBreeze.nextCloud(after: broken))
            XCTAssertNil(PixelBreeze.lean(broken, trees: 3))
            XCTAssertNil(PixelBreeze.nextLean(after: broken, trees: 3))
        }
    }

    func test樹梢大多數時候不動一次一棵只歪一格() {
        var moving = 0
        var seen: Set<Int> = []
        let ticks = 60000
        for tick in 0 ..< ticks {
            guard let lean = PixelBreeze.lean(now + Double(tick) * 0.1, trees: 3) else { continue }
            moving += 1
            seen.insert(lean.tree)
            XCTAssertEqual(abs(lean.side), 1)
        }
        XCTAssertEqual(seen, [0, 1, 2])
        XCTAssertGreaterThan(moving, 0)
        XCTAssertLessThan(Double(moving) / Double(ticks), 0.2)
        XCTAssertNil(PixelBreeze.lean(now, trees: 0))
        XCTAssertNil(PixelBreeze.nextLean(after: now, trees: 0))
    }

    func test樹只在樣子會變的時刻重畫中間都一樣() throws {
        var time = now
        var draws = 0
        while time < now + 600 {
            let next = try XCTUnwrap(PixelBreeze.nextLean(after: time, trees: 4))
            XCTAssertGreaterThan(next, time)
            let here = PixelBreeze.lean(time, trees: 4)
            for share in [0.25, 0.5, 0.9] {
                let middle = time + (next - time) * share
                XCTAssertEqual(PixelBreeze.lean(middle, trees: 4), here, "\(middle - now)")
            }
            time = next
            draws += 1
        }
        // 十分鐘一百輪，一輪最多畫六次
        XCTAssertLessThan(draws, 100 * (art.treeLeans.count + 1))
    }

    /// 截圖腳本定格的三個時刻（screens.sh 230–232）
    func test截圖定格的那幾秒() {
        XCTAssertNil(PixelBreeze.lean(0, trees: 3))
        XCTAssertEqual(PixelBreeze.lean(30.4, trees: 3), PixelBreeze.Lean(tree: 0, side: 1))
        XCTAssertEqual(PixelBreeze.lean(31, trees: 3), PixelBreeze.Lean(tree: 0, side: -1))
        XCTAssertEqual(PixelBreeze.cloudSway(PixelBreeze.cloudStep(30.4)), -6)
        XCTAssertEqual(PixelBreeze.cloudSway(PixelBreeze.cloudStep(24)), -4)
    }

    func test歪的只有上面那一截格子一格不少() {
        for tree in PixelArtScenery.swaying {
            let top = Int(Double(tree.height) * art.treeTop)
            XCTAssertGreaterThan(top, 0)
            for side in [1, -1] {
                let bent = tree.leaned(side)
                XCTAssertEqual(bent.height, tree.height)
                XCTAssertEqual(Set(bent.rows.map(\.count)), [tree.width + 2])
                for (row, pair) in zip(tree.rows, bent.rows).enumerated() {
                    let left = row < top ? 1 + side : 1
                    XCTAssertEqual(String(pair.1.dropFirst(left).prefix(tree.width)), pair.0)
                }
            }
        }
    }
}
