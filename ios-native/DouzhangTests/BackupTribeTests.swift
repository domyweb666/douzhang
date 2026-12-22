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
            #"{"v":1,"plots":{}}"#,
            #"{"v":1,"plots":{"0":\#(unpaid)}}"#,
            #"{"v":1,"plots":{"40":{"typeId":"t1","tier":0,"paid":50,"startedAt":1000}}}"#,
        ]
        for field in fields {
            let text = #"{"v":3,"settings":{},"days":{},"tribe":\#(field)}"#
            XCTAssertNil(BackupTribe.plots(in: text), field)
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
