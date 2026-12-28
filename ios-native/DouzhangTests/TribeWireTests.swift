@testable import Douzhang
import XCTest

/// 擺法寫成字、從字讀回來。來源不可信：一塊地不對只跳過那一塊，整檔不對整檔不讀。
final class TribeWireTests: XCTestCase {
    private let base = TribeSample.now
    /// 一個付滿的小東西
    private let good = #"{"typeId":"t1","tier":0,"paid":50,"startedAt":1000,"doneAt":1000}"#

    private func read(_ text: String) -> TribeSheet? {
        TribeWire.sheet(Data(text.utf8))
    }

    private func file(plots: String, marks: String = "") -> String {
        #"{"v":1,"plots":{\#(plots)},"marks":{\#(marks)}}"#
    }

    /// 一塊地的字：把 good 的某一欄換掉。
    private func plot(_ field: String, _ value: String) -> String {
        var fields = [
            "typeId": #""t1""#,
            "tier": "0",
            "paid": "50",
            "startedAt": "1000",
            "doneAt": "1000",
        ]
        fields[field] = value
        let body = fields.keys.sorted().map { #""\#($0)":\#(fields[$0] ?? "0")"# }
        return "{" + body.joined(separator: ",") + "}"
    }

    private func sample() -> TribeSheet {
        let house = TribePlot(typeId: "t2", tier: 1, paid: 100, startedAt: base, doneAt: base + 9)
        let small = TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: base, doneAt: base)
        let site = TribePlot(typeId: "t2", tier: 2, paid: 120, startedAt: base + 20, doneAt: nil)
        return TribeSheet(
            plots: [0: house, 7: small, 3: site],
            marks: [0: base + 9, 7: base + 2, 3: base + 20, 9: base + 4]
        )
    }

    // MARK: 寫

    func test寫出去讀回來一樣同樣的內容同樣的字() throws {
        let sheet = sample()
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertEqual(read(text), sheet)
        var again = TribeSheet()
        for index in [9, 3, 7, 0] {
            again.plots[index] = sheet.plots[index]
            again.marks[index] = sheet.marks[index]
        }
        XCTAssertEqual(TribeWire.text(again), text)
        XCTAssertTrue(text.contains(#""v":4"#))
        // 樹上沒點過：檔裡不多那兩欄
        XCTAssertFalse(text.contains(TreeWire.nodesKey))
        XCTAssertFalse(text.contains(TreeWire.swapsKey))
    }

    func test樹的狀態跟著擺法一起寫一起讀() throws {
        var sheet = sample()
        sheet.tree = TreeLog(
            nodes: ["learn:1:t2": TreeBuy(parts: ["t2": 50], time: base)],
            swaps: ["1797000000123": TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)]
        )
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertEqual(read(text), sheet)
        // 沒蓋東西、只點過節點的也寫得出去、讀得回來
        let bare = TribeSheet(tree: sheet.tree)
        XCTAssertFalse(bare.isEmpty)
        XCTAssertEqual(try read(XCTUnwrap(TribeWire.text(bare))), bare)
    }

    func test小數的時刻寫出去是整毫秒() throws {
        var sheet = TribeSheet(marks: [4: base + 0.5])
        sheet.plots[4] = TribePlot(
            typeId: "t1",
            tier: 0,
            paid: 50,
            startedAt: base + 0.75,
            doneAt: base + 0.25
        )
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertFalse(text.contains("."))
        let back = try XCTUnwrap(read(text))
        XCTAssertEqual(back.plots[4]?.startedAt, base)
        XCTAssertEqual(back.plots[4]?.doneAt, base)
        XCTAssertEqual(back.marks, [4: base])
    }

    func test寫不出去的數字回nil不當掉() {
        var sheet = TribeSheet(marks: [4: base])
        sheet.plots[4] = TribePlot(typeId: "t1", tier: 0, paid: 50, startedAt: .nan, doneAt: nil)
        XCTAssertNil(TribeWire.text(sheet))
    }

    // MARK: 整檔不讀

    func test沒有版本版本太新不是物件太大整檔不讀() {
        let bad = [
            #"{"plots":{"0":\#(good)}}"#,
            #"{"v":5,"plots":{"0":\#(good)}}"#,
            #"{"v":"1","plots":{}}"#,
            #"{"v":1.5,"plots":{}}"#,
            "[]",
            "{壞",
            "",
        ]
        for text in bad {
            XCTAssertNil(read(text), text)
        }
        XCTAssertNil(TribeWire.sheet(Data(count: Params.cloudTribeBytes + 1)))
        // 只有版本：讀得懂，是空的
        XCTAssertEqual(read(#"{"v":1}"#), TribeSheet())
        XCTAssertEqual(read(file(plots: #""0":\#(good)"#))?.plots.count, 1)
        // 第 2 版（加樹之前）、第 3 版與現在的第 4 版都讀
        for version in [2, 3, 4] {
            let text = #"{"v":\#(version),"plots":{"0":\#(good)}}"#
            XCTAssertEqual(read(text)?.plots.count, 1, text)
        }
        XCTAssertEqual(TribeWire.formatVersion, 4)
    }

    // MARK: 一塊一塊驗

    func test鍵不是零到三十五的平常寫法就跳過() {
        // 24 到 35 是鐵器、城邦開的那兩排，現在要收
        let keys = ["36", "-1", "007", "a", "+6", "5", "24", "35"]
        let plots = keys.map { #""\#($0)":\#(good)"# }.joined(separator: ",")
        let marks = keys.map { #""\#($0)":2000"# }.joined(separator: ",")
        let sheet = read(file(plots: plots, marks: marks))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [5, 24, 35])
        XCTAssertEqual(sheet?.marks, [5: 2000, 24: 2000, 35: 2000])
    }

    func test第四第五棟照收() {
        let fourth = #"{"typeId":"t2","tier":4,"paid":4800,"startedAt":1000,"doneAt":2000}"#
        let fifth = #"{"typeId":"t2","tier":5,"paid":99999,"startedAt":1000}"#
        let sheet = read(file(plots: #""0":\#(fourth),"30":\#(fifth)"#))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [0, 30])
        XCTAssertEqual(sheet?.plots[0]?.tier, 4)
        // 降價之前付的 4800 夾成現在的價錢，多付的自己回到餘額
        XCTAssertEqual(sheet?.plots[0]?.paid, 900)
        XCTAssertEqual(sheet?.plots[30]?.paid, TribeRule.cost(tier: 5))
        XCTAssertEqual(sheet?.plots[30]?.paid, 1200)
    }

    func test份數不對的那塊跳過別塊照收() {
        let plots = [
            #""0":\#(plot("paid", "1e300"))"#,
            #""1":\#(plot("paid", "1.5"))"#,
            #""2":\#(plot("paid", #""50""#))"#,
            #""3":\#(good)"#,
        ]
        let marks = #""0":2000,"1":2000,"2":2000,"3":2000"#
        let sheet = read(file(plots: plots.joined(separator: ","), marks: marks))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [3])
        XCTAssertEqual(sheet?.marks, [3: 2000])
    }

    func test份數超過價錢夾住負的小東西不算() {
        let house = #"{"typeId":"t2","tier":1,"paid":99999,"startedAt":1000}"#
        let plots = #""0":\#(house),"1":\#(plot("paid", "-5"))"#
        let sheet = read(file(plots: plots))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [0])
        XCTAssertEqual(sheet?.plots[0]?.paid, TribeRule.cost(tier: 1))
        XCTAssertEqual(sheet?.plots[0]?.doneAt, 1000)
        // 沒付滿的小東西被清理丟掉，留一個拆掉的時刻
        XCTAssertEqual(sheet?.marks, [0: 1000, 1: 1000])
    }

    func test第幾棟時刻標籤不對整塊連時刻跳過() {
        let long = String(repeating: "a", count: Params.cloudTribeIdChars + 1)
        let bad = [
            plot("tier", "6"),
            plot("tier", "-1"),
            plot("tier", #""0""#),
            plot("startedAt", "5e12"),
            plot("startedAt", "-1"),
            plot("startedAt", #""x""#),
            plot("doneAt", "5e12"),
            plot("doneAt", "null"),
            plot("typeId", #""""#),
            plot("typeId", "7"),
            plot("typeId", #""\#(long)""#),
            "[]",
        ]
        let plots = bad.enumerated().map { #""\#($0.offset)":\#($0.element)"# }
        let marks = bad.indices.map { #""\#($0)":2000"# }
        let text = file(plots: plots.joined(separator: ","), marks: marks.joined(separator: ","))
        XCTAssertEqual(read(text), TribeSheet())
    }

    func test時刻不對的那塊連地塊跳過只有時刻的照收() {
        let plots = #""0":\#(good),"1":\#(good),"2":\#(good)"#
        let marks = #""0":5e12,"1":"x","2":3000,"8":4000,"9":-1"#
        let sheet = read(file(plots: plots, marks: marks))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [2])
        XCTAssertEqual(sheet?.marks, [2: 3000, 8: 4000])
    }

    func test標籤編號剛好到上限照收() {
        let name = String(repeating: "a", count: Params.cloudTribeIdChars)
        let sheet = read(file(plots: #""0":\#(plot("typeId", #""\#(name)""#))"#))
        XCTAssertEqual(sheet?.plots[0]?.typeId, name)
    }

    func test沒有時刻的補上同一棟第二塊變成拆掉() {
        let house = #"{"typeId":"t2","tier":1,"paid":300,"startedAt":1000,"doneAt":2000}"#
        let sheet = read(file(plots: #""2":\#(house),"5":\#(house),"7":\#(good)"#))
        XCTAssertEqual(sheet?.plots.keys.sorted(), [2, 7])
        XCTAssertEqual(sheet?.marks, [2: 2000, 5: 2000, 7: 1000])
    }

    // MARK: 備份檔那一欄

    func test備份那一欄只帶地塊讀回來一樣() throws {
        let plots = sample().plots
        let text = try XCTUnwrap(TribeWire.json(TribeWire.object(plots: plots)))
        XCTAssertFalse(text.contains("marks"))
        let object = try JSONSerialization.jsonObject(with: Data(text.utf8))
        XCTAssertEqual(TribeWire.plots(object), plots)
        XCTAssertNil(TribeWire.plots("x"))
        XCTAssertNil(TribeWire.plots(nil))
        XCTAssertNil(TribeWire.plots(["v": 9, "plots": [String: Any]()] as [String: Any]))
        XCTAssertEqual(TribeWire.plots(["v": 1] as [String: Any]), [:])
    }
}
