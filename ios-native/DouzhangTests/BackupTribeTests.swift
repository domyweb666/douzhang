@testable import Douzhang
import XCTest

/// 備份檔裡部落的那一欄：插進原文、從匯入檔讀出來。插壞了等於沒有備份，所以每一種怪原文都要回原文。
final class BackupTribeTests: XCTestCase {
    private let base = TribeSample.now

    private var plots: [Int: TribePlot] {
        [
            0: TribePlot(typeId: "t2", tier: 1, paid: 100, startedAt: base, doneAt: base + 9),
            7: TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: base, doneAt: base),
        ]
    }

    /// 樹上點過一顆、換過一次物資
    private var tree: TreeLog {
        TreeLog(
            nodes: ["learn:1:t2": TreeBuy(parts: ["t2": 50], time: base)],
            swaps: ["1797000000123": TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)]
        )
    }

    private func stateText(doing: String = "") throws -> String {
        var state = SyncSample.state("2026-11-24", SyncSample.bean("r1", at: base))
        state.doing = doing
        return try StateEncoding.text(state)
    }

    // MARK: 插進去

    func test地上是空的回原文() throws {
        let text = try stateText()
        XCTAssertEqual(BackupTribe.spliced(text, plots: [:]), text)
    }

    func test插完番茄那邊一模一樣地塊讀得回來() throws {
        let text = try stateText()
        let next = BackupTribe.spliced(text, plots: plots)
        XCTAssertNotEqual(next, text)
        // 原文除了最後那個括號，前面一個字都沒動
        XCTAssertTrue(next.hasPrefix(String(text.dropLast())))
        XCTAssertEqual(try StateDecoding.parseBackup(next), try StateDecoding.parseBackup(text))
        XCTAssertEqual(BackupTribe.plots(in: next), plots)
        XCTAssertNil(BackupTribe.plots(in: text))
        // 插過的不再插第二次
        XCTAssertEqual(BackupTribe.spliced(next, plots: plots), next)
    }

    func test點過的節點與換過的物資跟著插進去讀得回來() throws {
        let text = try stateText()
        let sheet = TribeSheet(plots: plots, marks: [0: base + 9, 5: base], tree: tree)
        let next = BackupTribe.spliced(text, sheet: sheet)
        XCTAssertTrue(next.hasPrefix(String(text.dropLast())))
        XCTAssertEqual(try StateDecoding.parseBackup(next), try StateDecoding.parseBackup(text))
        // 地塊的時刻不進備份：匯入那一刻全部重新蓋
        XCTAssertEqual(BackupTribe.sheet(in: next), TribeSheet(plots: plots, tree: tree))
        XCTAssertEqual(BackupTribe.plots(in: next), plots)
        XCTAssertEqual(BackupTribe.spliced(next, sheet: sheet), next)
        // 只帶地塊的舊寫法讀出來樹是空的
        let old = BackupTribe.spliced(text, plots: plots)
        XCTAssertEqual(BackupTribe.sheet(in: old), TribeSheet(plots: plots))
        XCTAssertNil(BackupTribe.sheet(in: text))
    }

    func test沒蓋東西但點過節點的也帶地塊與樹都空才不插() throws {
        let text = try stateText()
        let bare = BackupTribe.spliced(text, sheet: TribeSheet(tree: tree))
        XCTAssertNotEqual(bare, text)
        XCTAssertEqual(BackupTribe.sheet(in: bare), TribeSheet(tree: tree))
        XCTAssertEqual(try StateDecoding.parseBackup(bare), try StateDecoding.parseBackup(text))
        // 只剩拆掉的時刻：沒有東西好帶
        XCTAssertEqual(BackupTribe.spliced(text, sheet: TribeSheet(marks: [3: base])), text)
        XCTAssertEqual(BackupTribe.spliced(text, sheet: TribeSheet()), text)
    }

    func test原文不是物件是空物件已經有這一欄都回原文() {
        let odd = [
            "這不是 JSON {",
            "{讀不懂",
            "[1,2]",
            "{}",
            "",
            "  ",
            #"{"v":3,"tribe":{}}"#,
            #"{"v":3,"tribe":null}"#,
        ]
        for text in odd {
            XCTAssertEqual(BackupTribe.spliced(text, plots: plots), text, text)
        }
    }

    func test結尾有換行有空白照樣插對() throws {
        let text = try stateText()
        for tail in ["\n", "  \n\n", "\r\n", "\t"] {
            let next = BackupTribe.spliced(text + tail, plots: plots)
            XCTAssertTrue(next.hasSuffix("}" + tail), tail)
            XCTAssertEqual(BackupTribe.plots(in: next), plots, tail)
            XCTAssertEqual(try StateDecoding.parseBackup(next), try StateDecoding.parseBackup(text))
        }
    }

    func test使用者寫的字裡有括號也插在最外面那一層() throws {
        let text = try stateText(doing: "寫完 } 這一章 {")
        let next = BackupTribe.spliced(text, plots: plots)
        XCTAssertEqual(BackupTribe.plots(in: next), plots)
        XCTAssertEqual(try StateDecoding.parseBackup(next).doing, "寫完 } 這一章 {")
    }

    func test寫不出去的地塊回原文() throws {
        let text = try stateText()
        let broken = [3: TribePlot(typeId: "t1", tier: 0, paid: 50, startedAt: .nan, doneAt: nil)]
        XCTAssertEqual(BackupTribe.spliced(text, plots: broken), text)
    }

    // MARK: 讀出來

    func test舊備份第一棟付三百的讀進來夾成一百還是蓋好的() {
        let house = #"{"typeId":"t2","tier":1,"paid":300,"startedAt":1000,"doneAt":2000}"#
        let field = #"{"v":1,"plots":{"0":\#(house)}}"#
        let found = BackupTribe.plots(in: #"{"v":3,"tribe":\#(field)}"#)
        XCTAssertEqual(found?[0]?.paid, 100)
        XCTAssertEqual(found?[0]?.doneAt, 2000)
    }

    func test匯入檔沒有這一欄讀不懂版本太新清完是空的都當沒有() {
        let unpaid = #"{"typeId":"t1","tier":0,"paid":10,"startedAt":1000}"#
        let fields = [
            #""x""#,
            "7",
            "null",
            "[]",
            "{}",
            #"{"plots":{}}"#,
            #"{"v":9,"plots":{"0":{"typeId":"t1","tier":0,"paid":50,"startedAt":1000}}}"#,
            #"{"v":4,"plots":{"0":{"typeId":"t1","tier":0,"paid":50,"startedAt":1000}}}"#,
            #"{"v":1,"plots":{}}"#,
            #"{"v":1,"plots":{"0":\#(unpaid)}}"#,
            #"{"v":1,"plots":{"40":{"typeId":"t1","tier":0,"paid":50,"startedAt":1000}}}"#,
        ]
        for field in fields {
            let text = #"{"v":3,"settings":{},"days":{},"tribe":\#(field)}"#
            XCTAssertNil(BackupTribe.plots(in: text), field)
            XCTAssertNil(BackupTribe.sheet(in: text), field)
        }
        XCTAssertNil(BackupTribe.plots(in: #"{"v":3,"settings":{},"days":{}}"#))
        XCTAssertNil(BackupTribe.plots(in: "{壞"))
        XCTAssertNil(BackupTribe.plots(in: "[]"))
    }

    func test匯入檔裡壞的那一塊跳過好的照收() {
        let good = #"{"typeId":"t1","tier":0,"paid":50,"startedAt":1000,"doneAt":2000}"#
        let field = #"{"v":1,"plots":{"2":\#(good),"3":{"typeId":"","tier":0},"x":\#(good)}}"#
        let found = BackupTribe.plots(in: #"{"v":3,"tribe":\#(field)}"#)
        XCTAssertEqual(found?.keys.sorted(), [2])
        XCTAssertEqual(found?[2]?.doneAt, 2000)
    }
}
