@testable import Douzhang
import XCTest

/// 樹的狀態寫成字、從字讀回來（擺法檔與備份的 tribe 那一欄）。來源不可信：一筆不對只丟那一筆
/// （規格 2.1、2.3、7.2 第 3、4、5、7 條）。
final class TreeWireTests: XCTestCase {
    private let base = TreeWireSample.base
    private let house = #"{"typeId":"t1","tier":1,"paid":100,"startedAt":1000,"doneAt":1000}"#

    private func read(_ text: String) -> TribeSheet? {
        TreeWireSample.read(text)
    }

    private func file(_ version: Int = 3, nodes: String = "", swaps: String = "") -> String {
        #"{"v":\#(version),"plots":{"0":\#(house)},"nodes":{\#(nodes)},"swaps":{\#(swaps)}}"#
    }

    private func buy(_ parts: String, time: String = "1000") -> String {
        #"{"parts":\#(parts),"time":\#(time)}"#
    }

    private func swap(_ from: String, _ into: String, _ gave: Int, _ got: Int) -> String {
        #"{"from":"\#(from)","to":"\#(into)","gave":\#(gave),"got":\#(got)}"#
    }

    private func sample() -> TribeSheet {
        TreeWireSample.sheet()
    }

    // MARK: 7.2-3

    func test寫出去再讀回來一樣版本是四() throws {
        let sheet = sample()
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertEqual(read(text), sheet)
        XCTAssertEqual(TribeWire.formatVersion, 4)
        for piece in [#""v":4"#, #""cost":540"#, #""to":"t2""#, #""join:plow""#] {
            XCTAssertTrue(text.contains(piece), piece)
        }
        // 備份那一欄：帶樹、不帶地塊的時刻
        let backup = TribeWire.backup(TribeWire.object(sheet))
        XCTAssertEqual(backup, TribeSheet(plots: sheet.plots, tree: sheet.tree))
        // 沒點過節點的檔沒有那兩欄
        let plain = try XCTUnwrap(TribeWire.text(TribeSheet(plots: sheet.plots)))
        XCTAssertFalse(plain.contains("nodes"))
        XCTAssertFalse(plain.contains("swaps"))
    }

    func test第一二版讀得進沒有樹當空的第五版不讀() throws {
        for version in [1, 2] {
            let old = try XCTUnwrap(read(#"{"v":\#(version),"plots":{"0":\#(house)}}"#))
            XCTAssertEqual(old.plots.keys.sorted(), [0])
            XCTAssertTrue(old.tree.isEmpty)
        }
        XCTAssertNil(read(file(5)))
        XCTAssertNil(read(#"{"plots":{},"nodes":{}}"#))
        let newer: JSONObject = ["v": 5, "plots": JSONObject()]
        XCTAssertNil(TribeWire.backup(newer))
        XCTAssertNotNil(read(file(3)))
        XCTAssertNotNil(read(file(4)))
    }

    /// 1.1.0 (123) 以前的 app 只認到 2（版本 <= 2 才讀）。新版寫出去的檔它整檔不讀，
    /// 才不會把新價錢蓋好的房子當成沒蓋完、再送物資進去。
    func test新版寫的檔丟給只認到二的判斷整檔不讀() throws {
        func oldReads(_ text: String) -> Bool {
            let object = BackupTribe.parsed(text) ?? [:]
            return JSONRead.int(object["v"]).map { $0 <= 2 } ?? false
        }
        XCTAssertFalse(try oldReads(XCTUnwrap(TribeWire.text(sample()))))
        XCTAssertFalse(try oldReads(XCTUnwrap(TribeWire.text(TribeSheet(plots: sample().plots)))))
        XCTAssertFalse(try oldReads(XCTUnwrap(TribeWire.json(TribeWire.object(sample())))))
        XCTAssertTrue(oldReads(#"{"v":2,"plots":{}}"#))
    }

    // MARK: 7.2-4

    func test壞的節點逐筆跳過好的與地塊照收() throws {
        let long = String(repeating: "x", count: TreeRule.keyChars + 1)
        let nodes = [
            #""tech:0:t1":\#(buy(#"{"t1":40}"#))"#,
            #""rite:2:t1":\#(buy(#"{"t1":160}"#, time: "1000.7"))"#,
            #""tech:1:t1":5"#,
            #""tech:2:t1":{"parts":{"t1":10}}"#,
            #""tech:3:t1":\#(buy(#"{"t1":10}"#, time: "5e12"))"#,
            #""tech:4:t1":\#(buy(#"{"t1":-1}"#))"#,
            #""rite:0:t1":\#(buy(#"{"t1":1.5}"#))"#,
            #""rite:1:t1":\#(buy(#""x""#))"#,
            #""\#(long)":\#(buy("{}"))"#,
        ]
        let sheet = try XCTUnwrap(read(file(nodes: nodes.joined(separator: ","))))
        XCTAssertEqual(sheet.tree.nodes.keys.sorted(), ["rite:2:t1", "tech:0:t1"])
        XCTAssertEqual(sheet.tree.nodes["rite:2:t1"], TreeBuy(parts: ["t1": 160], time: 1000))
        XCTAssertEqual(sheet.plots.keys.sorted(), [0])
        // 那一欄整個不是物件：當空的
        let odd = #"{"v":3,"plots":{"0":\#(house)},"nodes":7,"swaps":[]}"#
        XCTAssertEqual(read(odd)?.plots.count, 1)
        XCTAssertEqual(read(odd)?.tree, TreeLog())
    }

    func test壞的換物資逐筆跳過給的不是拿的兩倍不算() throws {
        let swaps = [
            #""1000":\#(swap("t1", "t2", 20, 10))"#,
            #""007":\#(swap("t1", "t2", 20, 10))"#,
            #""+5":\#(swap("t1", "t2", 20, 10))"#,
            #""1.5":\#(swap("t1", "t2", 20, 10))"#,
            #""5000000000000":\#(swap("t1", "t2", 20, 10))"#,
            #""1001":\#(swap("t1", "t1", 20, 10))"#,
            #""1002":\#(swap("t1", "t2", 0, 0))"#,
            #""1003":\#(swap("t1", "t2", 200_002, 100_001))"#,
            #""1004":\#(swap("t1", "t2", 21, 10))"#,
            #""1005":\#(swap("", "t2", 20, 10))"#,
            #""1006":{"from":"t1","to":"t2","gave":20}"#,
        ]
        let sheet = try XCTUnwrap(read(file(swaps: swaps.joined(separator: ","))))
        let good = TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)
        XCTAssertEqual(sheet.tree.swaps, ["1000": good])
    }

    func test不認得的鍵留著不算再寫出去還在() throws {
        let nodes = [
            #""spell:3:t1":\#(buy(#"{"t1":99999}"#))"#,
            #""learn:7:t1":\#(buy(#"{"t1":50}"#))"#,
            #""learn:01:t1":\#(buy(#"{"t1":50}"#))"#,
        ]
        let sheet = try XCTUnwrap(read(file(nodes: nodes.joined(separator: ","))))
        XCTAssertEqual(sheet.tree.nodes.count, 3)
        XCTAssertEqual(sheet.tree.nodes["spell:3:t1"]?.parts, ["t1": 99999])
        XCTAssertTrue(Grove.paidNothing(TribeSheet(tree: sheet.tree)))
        XCTAssertTrue(TreeEffects(sheet.tree).shows.isEmpty)
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertTrue(text.contains("spell:3:t1"))
        XCTAssertEqual(read(text), sheet)
    }

    func test付的比原價多當沒花節點照算點過() throws {
        let nodes = [
            #""learn:1:t1":\#(buy(#"{"t1":51}"#))"#,
            #""learn:2:t1":\#(buy(#"{"t1":80}"#))"#,
            #""join:plow":\#(buy(#"{"t1":101,"t2":100}"#))"#,
        ]
        let tree = try XCTUnwrap(read(file(nodes: nodes.joined(separator: ",")))).tree
        XCTAssertEqual(tree.nodes["learn:1:t1"]?.parts, [:])
        XCTAssertEqual(tree.nodes["join:plow"]?.parts, [:])
        XCTAssertEqual(tree.nodes["learn:2:t1"]?.parts, ["t1": 80])
        // 以前點亮付的都退了：記多少都不扣
        XCTAssertTrue(Grove.paidNothing(TribeSheet(tree: tree)))
        // 照算點過：犁的折扣還在
        XCTAssertEqual(TreeEffects(tree).cut("t1"), 5)
    }

    func test地塊記的價錢只收七折到原價付的夾在裡面() throws {
        func plot(_ cost: String) throws -> TribePlot {
            let text = #"{"typeId":"t1","tier":3,"paid":600,"startedAt":1000,"cost":\#(cost)}"#
            let sheet = try XCTUnwrap(read(#"{"v":3,"plots":{"0":\#(text)}}"#))
            return try XCTUnwrap(sheet.plots[0])
        }
        XCTAssertEqual(try plot("540").cost, 540)
        XCTAssertEqual(try plot("540").paid, 540)
        XCTAssertEqual(try plot("540").doneAt, 1000)
        XCTAssertEqual(try plot("420").paid, 420)
        for bad in ["419", "601", "540.5", #""540""#, "600"] {
            XCTAssertNil(try plot(bad).cost, bad)
            XCTAssertEqual(try plot(bad).paid, 600, bad)
        }
    }

    func test節點超過一千顆換物資超過兩千筆都丟最新的() {
        var log = TreeLog()
        for number in 0 ..< TreeRule.nodesMax + 5 {
            log.nodes["later:\(number)"] = TreeBuy(parts: [:], time: base + Double(number))
        }
        for number in 1 ... TreeRule.swapsMax + 3 {
            log.swaps[String(number)] = TreeSwap(from: "t1", into: "t2", gave: 2, got: 1)
        }
        let kept = TreeJoin.settled(log)
        XCTAssertEqual(kept.nodes.count, 1000)
        XCTAssertNotNil(kept.nodes["later:999"])
        XCTAssertNil(kept.nodes["later:1000"])
        XCTAssertEqual(kept.swaps.count, 2000)
        XCTAssertNotNil(kept.swaps["2000"])
        XCTAssertNil(kept.swaps["2001"])
        XCTAssertEqual(TreeJoin.settled(kept), kept)
    }
}

/// 樹的狀態跟著備份來回、最大的檔多大多快（規格 7.2 第 5、7 條）。
final class TreeWireLoadTests: XCTestCase {
    private let base = TreeWireSample.base

    // MARK: 7.2-5、7.2-7

    func test備份來回帶著節點與換物資沒蓋東西也帶() {
        let text = #"{"days":{},"lastLine":-1}"#
        let sample = TreeWireSample.sheet()
        let only = TribeSheet(tree: sample.tree)
        let spliced = BackupTribe.spliced(text, sheet: only)
        XCTAssertNotEqual(spliced, text)
        XCTAssertEqual(BackupTribe.sheet(in: spliced), only)
        XCTAssertNil(BackupTribe.plots(in: spliced))
        let whole = BackupTribe.spliced(text, sheet: sample)
        let want = TribeSheet(plots: sample.plots, tree: sample.tree)
        XCTAssertEqual(BackupTribe.sheet(in: whole), want)
        // 只有拆過的時刻、沒有東西也沒點過：不插
        XCTAssertEqual(BackupTribe.spliced(text, sheet: TribeSheet(marks: [3: base])), text)
        XCTAssertNil(BackupTribe.sheet(in: text))
    }

    func test兩千筆換物資加一千顆節點的檔在上限內重算在半秒內() throws {
        var sheet = TribeSheet()
        for number in 0 ..< 67 {
            let typeId = "t17970000000\(10 + number)"
            for branch in TreeBranch.allCases {
                for row in TreeRule.rows where sheet.tree.nodes.count < TreeRule.nodesMax {
                    let time = base + Double(sheet.tree.nodes.count)
                    let key = TreeSample.key(typeId, branch, row).text
                    sheet.tree.nodes[key] = TreeBuy(parts: [typeId: 1], time: time)
                }
            }
        }
        let trade = TreeSwap(from: "t1797000000010", into: "t1797000000011", gave: 20, got: 10)
        for number in 0 ..< TreeRule.swapsMax {
            sheet.tree.swaps[String(1_797_000_000_000 + number)] = trade
        }
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertLessThanOrEqual(text.utf8.count, Params.cloudTribeBytes)
        XCTAssertEqual(Params.cloudTribeBytes, 512 * 1024)
        let back = try XCTUnwrap(TreeWireSample.read(text))
        XCTAssertEqual(back.tree.nodes.count, 1000)
        XCTAssertEqual(back.tree.swaps.count, 2000)
        let state = TreeSample.state(["t1": 300])
        let begin = Date()
        let shot = Tribe.snapshot(state, plots: [:], tree: back.tree, now: base)
        XCTAssertLessThan(Date().timeIntervalSince(begin), 0.5)
        XCTAssertEqual(shot.tree.lines.count, 6)
    }
}

/// 兩個類別共用的那一份擺法與讀法。
private enum TreeWireSample {
    static let base = TribeSample.now

    static func read(_ text: String) -> TribeSheet? {
        TribeWire.sheet(Data(text.utf8))
    }

    /// 一塊蓋好的地、兩顆點過的節點、一筆換物資，地塊帶著動過的時刻。
    static func sheet() -> TribeSheet {
        var sheet = TribeSheet(marks: [0: base + 9, 4: base + 2])
        sheet.plots[0] = TribePlot(
            typeId: "t1",
            tier: 3,
            paid: 540,
            startedAt: base,
            doneAt: base + 9,
            cost: 540
        )
        sheet.tree.nodes = [
            "learn:1:t1": TreeBuy(parts: ["t1": 50], time: base),
            "join:plow": TreeBuy(parts: ["t1": 100, "t2": 100], time: base + 3),
        ]
        sheet.tree.swaps = ["1797000000123": TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)]
        return sheet
    }
}
