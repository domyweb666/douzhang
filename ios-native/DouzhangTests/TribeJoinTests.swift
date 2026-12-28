@testable import Douzhang
import XCTest

/// 幾台的擺法合成一份：逐塊地後改的贏（.vibe/update-feel-1220/X-部落第二批規格.md 1.1）。
final class TribeJoinTests: XCTestCase {
    private let base = TribeSample.now

    /// 小東西：一定是付滿、蓋好的。
    private func small(_ typeId: String, at time: Millis) -> TribePlot {
        TribePlot(
            typeId: typeId,
            tier: 0,
            paid: TribeRule.smallCost,
            startedAt: time,
            doneAt: time
        )
    }

    /// 蓋好的大房子。
    private func house(_ typeId: String, tier: Int = 1, at time: Millis) -> TribePlot {
        TribePlot(
            typeId: typeId,
            tier: tier,
            paid: TribeRule.cost(tier: tier) ?? 0,
            startedAt: time,
            doneAt: time
        )
    }

    /// 第一棟的工地，付了一部分。
    private func site(_ typeId: String, paid: Int, at time: Millis) -> TribePlot {
        TribePlot(typeId: typeId, tier: 1, paid: paid, startedAt: time, doneAt: nil)
    }

    /// 只有一塊地的一份。plot 給 nil 就是那個時刻拆掉了。
    private func sheet(_ index: Int, _ plot: TribePlot?, mark: Millis) -> TribeSheet {
        var sheet = TribeSheet(marks: [index: mark])
        sheet.plots[index] = plot
        return sheet
    }

    func test沒有別台原封不動() {
        let mine = TribeSheet(
            plots: [0: small("t1", at: base), 3: site("t2", paid: 60, at: base)],
            marks: [0: base, 3: base + 5, 9: base + 2]
        )
        XCTAssertEqual(TribeJoin.merged(mine, []), mine)
        XCTAssertEqual(TribeJoin.merged(mine, [TribeSheet()]), mine)
        XCTAssertEqual(TribeJoin.merged(mine, [mine]), mine)
        XCTAssertEqual(TribeJoin.merged(TribeSheet(), []), TribeSheet())
    }

    func test一邊有就拿有的() {
        let theirs = sheet(4, small("t1", at: base), mark: base)
        XCTAssertEqual(TribeJoin.merged(TribeSheet(), [theirs]), theirs)
        XCTAssertEqual(TribeJoin.merged(theirs, [TribeSheet()]), theirs)
        // 各有各的地：都留
        let mine = sheet(8, small("t3", at: base), mark: base + 1)
        let both = TribeJoin.merged(mine, [theirs])
        XCTAssertEqual(both.plots.keys.sorted(), [4, 8])
        XCTAssertEqual(both.marks, [4: base, 8: base + 1])
    }

    func test晚的贏拆掉贏過較舊的蓋() {
        let built = sheet(2, small("t1", at: base), mark: base)
        let cleared = sheet(2, nil, mark: base + 1)
        for merged in [TribeJoin.merged(built, [cleared]), TribeJoin.merged(cleared, [built])] {
            XCTAssertTrue(merged.plots.isEmpty)
            XCTAssertEqual(merged.marks, [2: base + 1])
        }
    }

    func test拆掉後另一台重蓋會回來() {
        let cleared = sheet(2, nil, mark: base + 1)
        let rebuilt = sheet(2, small("t3", at: base + 2), mark: base + 2)
        for merged in [TribeJoin.merged(cleared, [rebuilt]), TribeJoin.merged(rebuilt, [cleared])] {
            XCTAssertEqual(merged, rebuilt)
        }
    }

    /// 真的拆掉一定比蓋的晚（stamp），同一刻的空格只會是清理重複時留下的。
    func test同一刻有東西的贏空的晚一毫秒拆掉的贏() {
        let built = sheet(2, small("t1", at: base), mark: base)
        let cleared = sheet(2, nil, mark: base)
        XCTAssertEqual(TribeJoin.merged(built, [cleared]), built)
        XCTAssertEqual(TribeJoin.merged(cleared, [built]), built)
        let real = sheet(2, nil, mark: TribeJoin.stamp(base, after: base))
        XCTAssertEqual(TribeJoin.merged(built, [real]), real)
        XCTAssertEqual(TribeJoin.merged(real, [built]), real)
    }

    func test同一刻兩個不同的東西不看左右順序() {
        let one = sheet(0, small("t1", at: base), mark: base)
        let two = sheet(0, small("t3", at: base), mark: base)
        let left = TribeJoin.merged(one, [two])
        XCTAssertEqual(left, TribeJoin.merged(two, [one]))
        // 照內容的字比、取大的
        XCTAssertEqual(left.plots[0]?.typeId, "t3")
        XCTAssertEqual(left.marks, [0: base])
    }

    func test新手機一塊加舊手機十五塊合完十六塊() {
        var old = TribeSheet()
        for index in 0 ..< 15 {
            old.plots[index] = small("t1", at: base)
            old.marks[index] = base
        }
        let fresh = sheet(20, small("t3", at: base + 9), mark: base + 9)
        let merged = TribeJoin.merged(fresh, [old])
        XCTAssertEqual(merged.plots.count, 16)
        XCTAssertEqual(merged.plots[20]?.typeId, "t3")
        XCTAssertEqual(merged, TribeJoin.merged(old, [fresh]))
    }

    func test同一棟兩台各蓋留時刻晚的另一塊變成拆掉() {
        let mine = sheet(5, house("t2", at: base + 9), mark: base + 9)
        let theirs = sheet(2, house("t2", at: base), mark: base)
        let merged = TribeJoin.merged(mine, [theirs])
        XCTAssertEqual(merged.plots.keys.sorted(), [5])
        XCTAssertEqual(merged.marks, [2: base, 5: base + 9])
        XCTAssertEqual(merged, TribeJoin.merged(theirs, [mine]))
        // 合完的再傳給還有那一塊的那台：那一塊也跟著沒了
        XCTAssertEqual(TribeJoin.merged(theirs, [merged]), merged)
        // 同一刻才看編號：留前面的
        let same = TribeJoin.merged(mine, [sheet(2, house("t2", at: base), mark: base + 9)])
        XCTAssertEqual(same.plots.keys.sorted(), [2])
    }

    func test兩台各送同一個工地取晚的() {
        let mine = sheet(3, site("t2", paid: 30, at: base), mark: base + 1)
        let theirs = sheet(3, site("t2", paid: 80, at: base), mark: base + 2)
        XCTAssertEqual(TribeJoin.merged(mine, [theirs]).plots[3]?.paid, 80)
        XCTAssertEqual(TribeJoin.merged(theirs, [mine]).plots[3]?.paid, 80)
    }

    func test三台一起合() {
        let one = sheet(0, small("t1", at: base), mark: base)
        let two = sheet(0, nil, mark: base + 3)
        let three = sheet(6, site("t2", paid: 90, at: base), mark: base + 1)
        let merged = TribeJoin.merged(one, [two, three])
        XCTAssertEqual(merged.plots.keys.sorted(), [6])
        XCTAssertEqual(merged.marks, [0: base + 3, 6: base + 1])
        XCTAssertEqual(merged, TribeJoin.merged(three, [one, two]))
    }

    func test時刻取整毫秒範圍外的時刻丟掉() {
        var mine = sheet(1, small("t1", at: base + 0.4), mark: base + 0.9)
        mine.marks[36] = base
        mine.marks[-1] = base
        let merged = TribeJoin.merged(mine, [])
        XCTAssertEqual(merged.plots[1], small("t1", at: base))
        XCTAssertEqual(merged.marks, [1: base])
        XCTAssertEqual(TribeJoin.settled(mine), merged)
        // 24 到 35 是後來開的兩排：時刻照留
        mine.marks[24] = base
        mine.marks[35] = base + 2
        XCTAssertEqual(TribeJoin.settled(mine).marks, [1: base, 24: base, 35: base + 2])
    }

    func test蓋章一定比舊的大而且是整毫秒() {
        XCTAssertEqual(TribeJoin.stamp(base, after: nil), base)
        XCTAssertEqual(TribeJoin.stamp(base + 0.7, after: nil), base)
        XCTAssertEqual(TribeJoin.stamp(base, after: base), base + 1)
        // 手機時鐘往回調過
        XCTAssertEqual(TribeJoin.stamp(base - 500, after: base + 3), base + 4)
        let odd = TribeJoin.stamp(5, after: 9.5)
        XCTAssertGreaterThan(odd, 9.5)
        XCTAssertEqual(odd, odd.rounded(.down))
    }

    func test沒有時刻的地塊補蓋好或動工那一刻() {
        var done = house("t2", at: base)
        done.doneAt = base + 7
        var begun = site("t3", paid: 10, at: base + 3.5)
        begun.tier = 2
        let raw = TribeSheet(
            plots: [0: done, 1: begun, 2: small("t1", at: base)],
            marks: [2: base + 99]
        )
        let filled = TribeJoin.filled(raw)
        XCTAssertEqual(filled.plots, raw.plots)
        XCTAssertEqual(filled.marks, [0: base + 7, 1: base + 3, 2: base + 99])
    }
}
