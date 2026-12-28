@testable import Douzhang
import XCTest

/// 真的動工時，地塊的時刻帶小數（TimeText.nowMillis），重開 app 也還是小數。
/// 備份檔裡一律是整毫秒，讀回來比對時不能因此以為插壞了、整欄不帶。
final class BackupTribeTimeTests: XCTestCase {
    /// 畫面傳進來的那種時刻
    private func yard(_ amounts: [String: Int]) -> TreeYardSample {
        var made = TreeYardSample(amounts)
        made.now += 0.25
        return made
    }

    /// 備份一次再讀回來。時刻是整毫秒，其他一樣。
    private func check(
        _ yard: TreeYardSample,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let text = try StateEncoding.text(yard.state)
        let sheet = TribeSheet(plots: yard.plots, marks: [0: yard.now], tree: yard.tree)
        let next = BackupTribe.spliced(text, sheet: sheet)
        let found = try XCTUnwrap(BackupTribe.sheet(in: next), file: file, line: line)
        let whole = yard.plots.mapValues { plot in
            var made = plot
            made.startedAt = plot.startedAt.rounded(.down)
            made.doneAt = plot.doneAt?.rounded(.down)
            return made
        }
        XCTAssertEqual(found.plots, whole, file: file, line: line)
        XCTAssertEqual(found.tree, yard.tree, file: file, line: line)
        XCTAssertTrue(found.marks.isEmpty, file: file, line: line)
        // 番茄那邊一個字都沒動
        XCTAssertTrue(next.hasPrefix(String(text.dropLast())), file: file, line: line)
    }

    func test動工還沒蓋好的讀得回來() throws {
        var yard = yard(["t2": 60])
        // 以前的工地：新的蓋法一次付清，地上不會再多這種
        yard.plots[3] = TribePlot(typeId: "t2", tier: 1, paid: 60, startedAt: yard.now)
        XCTAssertNotEqual(yard.now, yard.now.rounded(.down))
        try check(yard)
    }

    func test蓋好的讀得回來() throws {
        var yard = yard(["t2": 120, "t4": 40])
        XCTAssertTrue(try yard.start("t2", tier: 1, at: 3).get().finished)
        XCTAssertEqual(yard.plots[3]?.doneAt, yard.now)
        try check(yard)
    }

    func test點過節點的讀得回來() throws {
        var yard = yard(["t2": 500, "t4": 40])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        yard.light("t2", .learn, 1)
        XCTAssertEqual(yard.tree.nodes.count, 1)
        try check(yard)
    }

    func test換過物資的讀得回來() throws {
        var yard = yard(["t1": 200, "c1": 40])
        _ = try yard.start("t1", tier: 1, at: 0).get()
        let market = TreeSample.key("t1", .tech, 4)
        yard.tree.nodes[market.text] = TreeBuy(parts: [:], time: yard.now.rounded(.down))
        _ = try yard.swap(from: "t1", into: "t2", got: 10).get()
        XCTAssertEqual(yard.tree.swaps.count, 1)
        try check(yard)
    }
}
