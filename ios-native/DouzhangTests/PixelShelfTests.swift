@testable import Douzhang
import XCTest

/// 擺出來的那排、頭上有泡泡的村民、出門的村民與人影：排在哪、點得到哪。
final class PixelShelfTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    /// 一般手機：一點三個像素、一格 9 個像素、橫的 131 格
    private let phone = PixelFieldGrid(
        size: CGSize(width: 393, height: 874),
        horizonY: 562,
        displayScale: 3
    )
    /// 剛好 120 格寬的手機（1206 像素）
    private let snug = PixelFieldGrid(
        size: CGSize(width: 402, height: 874),
        horizonY: 520,
        displayScale: 3
    )
    /// 小手機：一格只有兩點
    private let small = PixelFieldGrid(
        size: CGSize(width: 375, height: 667),
        horizonY: 455,
        displayScale: 2
    )

    private var grids: [PixelFieldGrid] {
        [phone, snug, small]
    }

    private func center(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }

    // MARK: 擺出來的那排

    func test一到六樣都在畫面裡而且置中() {
        for grid in grids {
            for count in 1 ... TripRule.shelfMax {
                let plan = grid.shelf(count: count)
                XCTAssertEqual(plan.count, count)
                XCTAssertEqual(plan.pitch, art.shelfSlot + art.shelfGap)
                let end = plan.start + (count - 1) * plan.pitch + art.shelfSlot
                XCTAssertGreaterThanOrEqual(plan.start, 0)
                XCTAssertLessThanOrEqual(end, grid.cols)
                // 左右留的空差不到兩格
                XCTAssertLessThanOrEqual(abs(plan.start - (grid.cols - end)), 1)
            }
        }
    }

    func test超過六樣只擺六樣格數不夠就少擺() {
        XCTAssertEqual(phone.shelf(count: 9).count, TripRule.shelfMax)
        XCTAssertEqual(phone.shelf(count: 0).count, 0)
        XCTAssertEqual(phone.shelf(count: -2).count, 0)
        // 很窄的畫面：一格不能再小了，放得下幾樣就幾樣
        let narrow = PixelFieldGrid(
            size: CGSize(width: 60, height: 300),
            horizonY: 100,
            displayScale: 1
        )
        XCTAssertEqual(narrow.cols, 60)
        let plan = narrow.shelf(count: 6)
        XCTAssertEqual(plan.count, 3)
        let end = plan.start + (plan.count - 1) * plan.pitch + art.shelfSlot
        XCTAssertLessThanOrEqual(end, narrow.cols)
        let empty = PixelFieldGrid(size: .zero, horizonY: 0, displayScale: 3)
        XCTAssertEqual(empty.shelf(count: 6).count, 0)
        XCTAssertNil(empty.shelfIndex(at: .zero, in: empty.shelf(count: 6)))
    }

    func test兩邊有儀式時擠在中間不被擋到() throws {
        let both: [TribeSpiritKind] = [.chatter, .knocker]
        let left = try XCTUnwrap(PixelArt.ritual(.chatter)).width + art.spiritInset
        let right = try XCTUnwrap(PixelArt.ritual(.knocker)).width + art.spiritInset
        for grid in grids {
            for count in 1 ... TripRule.shelfMax {
                let plan = grid.shelf(count: count, learned: both)
                let end = plan.start + (count - 1) * plan.pitch + art.shelfSlot
                XCTAssertEqual(plan.count, count)
                XCTAssertGreaterThanOrEqual(plan.start, left, "\(count)")
                XCTAssertLessThanOrEqual(end, grid.cols - right, "\(count)")
                XCTAssertGreaterThanOrEqual(plan.pitch, art.shelfTight, "\(count)")
            }
        }
        // 擺得少、碰不到儀式的時候跟沒有儀式一樣
        XCTAssertEqual(phone.shelf(count: 2, learned: both), phone.shelf(count: 2))
    }

    func test每一樣都點得到而且框至少四十四點() {
        for grid in grids {
            for learned in [[], [TribeSpiritKind.chatter, .knocker]] {
                let plan = grid.shelf(count: 6, learned: learned)
                for index in 0 ..< plan.count {
                    let frame = grid.shelfFrame(index, in: plan)
                    XCTAssertGreaterThanOrEqual(frame.width, 44)
                    XCTAssertGreaterThanOrEqual(frame.height, 44)
                    XCTAssertEqual(grid.shelfIndex(at: center(frame), in: plan), index)
                }
            }
        }
    }

    func test點擺出來的不會搶到地塊() {
        for grid in grids {
            let plan = grid.shelf(count: 6)
            for plot in 0 ..< grid.shown {
                let point = center(grid.frame(of: plot))
                XCTAssertNil(grid.shelfIndex(at: point, in: plan), "\(plot)")
            }
        }
        XCTAssertEqual(phone.shelfFrame(6, in: phone.shelf(count: 6)), .zero)
        XCTAssertEqual(phone.shelfFrame(-1, in: phone.shelf(count: 6)), .zero)
    }

    // MARK: 泡泡

    func test泡泡的框至少四十四點在畫面裡包住村民() {
        for grid in grids {
            let frame = grid.askFrame
            XCTAssertGreaterThanOrEqual(frame.width, 44)
            XCTAssertGreaterThanOrEqual(frame.height, 44)
            XCTAssertGreaterThanOrEqual(frame.minX, 0)
            XCTAssertLessThanOrEqual(frame.maxX, CGFloat(grid.widthPx) / grid.scale)
            XCTAssertEqual(frame.maxY, CGFloat(grid.frontFoot) / grid.scale, accuracy: 0.001)
            // 站在營火左邊，不疊到火
            let folk = PixelArtSpirits.villager.width
            let fire = grid.fireCol(width: PixelArtScenery.campfire.width)
            XCTAssertLessThan(grid.askCol(width: folk) + folk, fire)
        }
    }

    // MARK: 人影與出門

    func test人影最多四個從左一成走到右九成() {
        XCTAssertEqual(phone.trekCols(PixelTrek(count: 0, progress: 0.5)), [])
        XCTAssertEqual(phone.trekCols(PixelTrek(count: -1, progress: 0.5)), [])
        XCTAssertEqual(phone.trekCols(PixelTrek(count: 9, progress: 0.5)).count, 4)
        for grid in grids {
            let low = Double(grid.cols) * art.trekFrom
            let high = Double(grid.cols) * art.trekInto
            var last = 0
            for step in 0 ... 60 {
                let trek = PixelTrek(count: 4, progress: Double(step) / 60)
                let cols = grid.trekCols(trek)
                XCTAssertGreaterThanOrEqual(cols[0], last)
                XCTAssertGreaterThanOrEqual(Double(cols[0]), low - 1)
                XCTAssertLessThanOrEqual(Double(cols[3] + 3), high + 1)
                last = cols[0]
            }
            XCTAssertEqual(Double(last + 18), high, accuracy: 1)
        }
        for broken in [Double.nan, Double.infinity, -Double.infinity] {
            XCTAssertEqual(phone.trekCols(PixelTrek(count: 1, progress: broken)).count, 1)
        }
    }

    func test出門時其他人都走出右邊留下的站在營火旁邊() {
        let start = 800_000_000.0
        for grid in grids {
            for index in 0 ..< TribeRule.folkMax {
                let from = grid.leavingCol(index, width: 8, start: start, past: 0)
                let here = grid.col(PixelFolk.walk(index: index, time: start), width: 8)
                XCTAssertEqual(from, here, "\(index)")
                let done = grid.leavingCol(index, width: 8, start: start, past: art.leaveTime)
                if index == 0 {
                    XCTAssertEqual(done, grid.keeperCol(width: 8))
                } else {
                    XCTAssertGreaterThanOrEqual(done, grid.cols, "\(index)")
                }
                let late = grid.leavingCol(index, width: 8, start: start, past: .infinity)
                XCTAssertEqual(late, done, "\(index)")
            }
            let fire = grid.fireCol(width: PixelArtScenery.campfire.width)
            XCTAssertLessThan(grid.keeperCol(width: 8) + 8, fire)
        }
    }
}

/// 點下去算誰的：泡泡、擺出來的、精怪、地塊。
@MainActor
final class PixelTouchTests: XCTestCase {
    /// 記下叫到誰
    private final class Log {
        var calls: [String] = []
    }

    private let log = Log()
    private let dog = TripItem.find(TripFind(place: .forest, tool: .bare, depth: 1))
    private let grid = PixelFieldGrid(
        size: CGSize(width: 393, height: 874),
        horizonY: 562,
        displayScale: 3
    )

    private func makeField(spirits: [TribeSpiritKind] = []) -> PixelField {
        let record = log
        var field = PixelField(
            era: .stone,
            plots: Array(repeating: .empty, count: TribeRule.plotCount),
            folk: 3,
            hasFire: true,
            spirits: spirits,
            learned: [],
            horizonY: 562,
            label: { _ in "" },
            onTap: { record.calls.append("plot-\($0)") }
        )
        field.onSpirit = { record.calls.append($0.rawValue) }
        field.onItem = { record.calls.append($0.id) }
        field.onAsk = { record.calls.append("ask") }
        // 停著：精怪固定在 roamRest 那一刻的位置
        field.paused = true
        return field
    }

    private func center(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }

    func test沒給新欄位時只點得到地塊() {
        let field = makeField()
        field.touch(center(grid.askFrame), grid: grid)
        field.touch(center(grid.shelfFrame(0, in: grid.shelf(count: 1))), grid: grid)
        XCTAssertFalse(log.calls.contains("ask"))
        XCTAssertFalse(log.calls.contains(dog.id))
        log.calls = []
        field.touch(center(grid.frame(of: 7)), grid: grid)
        XCTAssertEqual(log.calls, ["plot-7"])
    }

    func test泡泡擋在地塊前面擺出來的點得到() {
        var field = makeField()
        field.asking = true
        field.shelf = [dog]
        // 泡泡的上半截疊在最後一排地上
        let bubble = CGPoint(x: grid.askFrame.midX, y: grid.askFrame.minY + 1)
        XCTAssertNotNil(grid.plot(at: bubble))
        field.touch(bubble, grid: grid)
        field.touch(center(grid.shelfFrame(0, in: grid.shelf(count: 1))), grid: grid)
        XCTAssertEqual(log.calls, ["ask", dog.id])
    }

    func test精怪疊在地塊前面() {
        let field = makeField(spirits: [.chatter])
        let rest = Tokens.TribeArt.roamRest
        field.touch(center(grid.frame(of: .chatter, time: rest)), grid: grid)
        XCTAssertEqual(log.calls, [TribeSpiritKind.chatter.rawValue])
    }

    func test出門之後泡泡與擺出來的都不在() {
        var field = makeField()
        field.asking = true
        field.shelf = [dog]
        field.trek = PixelTrek(count: 2, progress: 0.5)
        XCTAssertFalse(field.showsAsk)
        XCTAssertEqual(field.shownShelf, [])
        field.touch(center(grid.shelfFrame(0, in: grid.shelf(count: 1))), grid: grid)
        XCTAssertFalse(log.calls.contains(dog.id))
    }
}
