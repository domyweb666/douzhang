@testable import Douzhang
import XCTest

/// 寫壞的只丟那一筆，不當掉、不拖垮別的（2.4 第 5 條），與最大的檔多大多快（第 7 條）。
final class GroveBrokenTests: XCTestCase {
    private let good = #"{"typeId":"t1","tier":1,"paid":100,"startedAt":1000,"doneAt":1000}"#

    private func grove(_ item: String, parts: String = #"{"grain":240,"wood":160}"#) -> String {
        #"{"typeId":"t2","tier":2,"paid":400,"startedAt":1000,"doneAt":1000,"#
            + #""item":\#(item),"parts":\#(parts)}"#
    }

    private func file(plot: String) -> String {
        #"{"v":4,"plots":{"0":\#(good),"3":\#(plot)},"marks":{"0":1000,"3":1000}}"#
    }

    func test壞的item那一塊連時刻不收別塊照收() {
        for bad in [#""earth:6""#, #""moon:1""#, #""""#, "7", "null", "[]", #""earth:02""#] {
            for sheet in GroveSample.both(file(plot: grove(bad))) {
                XCTAssertEqual(sheet?.plots.keys.sorted(), [0], bad)
                XCTAssertEqual(sheet?.marks, [0: 1000], bad)
            }
        }
    }

    /// 舊寫法的一塊哪一欄型別不對，只丟那一塊（連時刻），別塊照收。
    func test舊寫法型別寫壞只丟那一塊() {
        let bad = [
            #"{"typeId":"t2","tier":"1","paid":100,"startedAt":1000}"#,
            #"{"typeId":"t2","tier":1,"paid":"100","startedAt":1000}"#,
            #"{"typeId":"t2","tier":1,"paid":null,"startedAt":1000}"#,
            #"{"typeId":"t2","tier":1,"paid":1.5,"startedAt":1000}"#,
            #"{"typeId":"t2","tier":[],"paid":{},"startedAt":1000}"#,
            #"{"typeId":"t2","tier":1,"paid":100,"startedAt":"x"}"#,
            #"{"typeId":"t2","tier":1,"paid":100}"#,
            #"{"typeId":7,"tier":1,"paid":100,"startedAt":1000}"#,
            "7", "null", "[]", "{}",
        ]
        for plot in bad {
            for sheet in GroveSample.both(file(plot: plot)) {
                XCTAssertEqual(sheet?.plots.keys.sorted(), [0], plot)
                XCTAssertEqual(sheet?.marks, [0: 1000], plot)
            }
        }
    }

    /// 有 item 的，第幾棟與付的總和本來就照 item、明細重算：那兩欄寫壞房子還在。
    func test有item的第幾棟與付的總和寫壞房子還在() {
        let more = #""startedAt":1000,"doneAt":1000,"item":"earth:2","#
            + #""parts":{"grain":240,"wood":160}}"#
        for odd in [#""tier":"x","paid":100,"#, #""tier":1,"paid":null,"#, ""] {
            for sheet in GroveSample.both(file(plot: #"{"typeId":"t2",\#(odd)\#(more)"#)) {
                XCTAssertEqual(sheet?.plots[3], GroveSample.plot("earth:2", at: 1000), odd)
                XCTAssertEqual(sheet?.plots.count, 2, odd)
            }
        }
    }

    func test付的明細只留那兩種夾在原價內總和重算房子都在() {
        let cases: [(String, [Int])] = [
            (#"{"grain":240,"wood":160}"#, [240, 160]),
            (#"{"grain":170,"wood":112}"#, [170, 112]),
            (#"{"grain":9999,"wood":-5,"stone":40}"#, [240, 0]),
            (#"{"grain":"x","wood":160}"#, [0, 160]),
            (#"{"grain":1.5,"wood":160}"#, [0, 160]),
            ("{}", [0, 0]),
            ("7", [0, 0]),
            ("null", [0, 0]),
        ]
        for (parts, left) in cases {
            for sheet in GroveSample.both(file(plot: grove(#""earth:2""#, parts: parts))) {
                let plot = sheet?.plots[3]
                XCTAssertEqual(plot?.parts, ["grain": left[0], "wood": left[1]], parts)
                XCTAssertEqual(plot?.paid, left[0] + left[1], parts)
                XCTAssertEqual(plot?.doneAt, 1000, parts)
                XCTAssertEqual(sheet?.plots.count, 2, parts)
            }
        }
    }

    func test第幾棟照item沒有蓋好時刻的補動工那一刻不留舊價錢() {
        let odd = #"{"typeId":"t2","tier":4,"paid":1,"cost":70,"startedAt":1000,"#
            + #""item":"earth:1","parts":{"grain":60,"clay":40}}"#
        for sheet in GroveSample.both(#"{"v":4,"plots":{"3":\#(odd)}}"#) {
            XCTAssertEqual(sheet?.plots[3], GroveSample.plot("earth:1", at: 1000))
        }
    }

    func test壞的carry逐筆不收() {
        let long = String(repeating: "r", count: GroveCarry.keyChars + 1)
        let list = [
            #""r1":[["wood",160],["grain",35]]"#,
            #""r2":[["wood",100000]]"#,
            #""r3":[["gold",5]]"#,
            #""r4":[["wood",0]]"#,
            #""r5":[["wood",100001]]"#,
            #""r6":[["wood",1],["grain",1],["clay",1]]"#,
            #""r7":[]"#,
            #""r8":[["wood"]]"#,
            #""r9":[["wood",5,5]]"#,
            #""r10":[["wood","5"]]"#,
            #""r11":{"wood":5}"#,
            #""r12":7"#,
            #""r13":[["wood",5],["gold",5]]"#,
            #""r14":[["wood",1.5]]"#,
            #""r15":null"#,
            #""":[["wood",5]]"#,
            #""\#(long)":[["wood",5]]"#,
        ]
        let text = #"{"v":4,"plots":{"0":\#(good)},"carry":{\#(list.joined(separator: ","))}}"#
        for sheet in GroveSample.both(text) {
            XCTAssertEqual(sheet?.carry.keys.sorted(), ["r1", "r2"])
            XCTAssertEqual(sheet?.plots.count, 1)
        }
        for odd in ["7", "[]", "null", #""x""#] {
            for sheet in GroveSample.both(#"{"v":4,"plots":{"0":\#(good)},"carry":\#(odd)}"#) {
                XCTAssertEqual(sheet?.carry, [:], odd)
                XCTAssertEqual(sheet?.plots.count, 1, odd)
            }
        }
    }

    func test壞的pin當沒有() {
        let bad = [
            "7", "null", "[]", "{}", #"{"item":"earth:2"}"#, #"{"time":1000}"#,
            #"{"item":"earth:9","time":1000}"#, #"{"item":"earth:0","time":1000}"#,
            #"{"item":7,"time":1000}"#, #"{"item":"earth:2","time":"x"}"#,
            #"{"item":"earth:2","time":5e12}"#, #"{"item":"earth:2","time":-1}"#,
        ]
        for pin in bad {
            for sheet in GroveSample.both(#"{"v":4,"plots":{"0":\#(good)},"pin":\#(pin)}"#) {
                XCTAssertNotNil(sheet, pin)
                XCTAssertNil(sheet?.pin, pin)
                XCTAssertEqual(sheet?.plots.count, 1, pin)
            }
        }
        for sheet in GroveSample.both(#"{"v":4,"pin":{"item":"","time":1000.7}}"#) {
            XCTAssertEqual(sheet?.pin, GrovePin(item: "", time: 1000))
        }
    }

    // MARK: 上限

    func test超過五千筆丟編號最新的() {
        var carry: [String: [GroveLoad]] = ["r999": [GroveSample.load(.clay, 1)]]
        for number in 0 ... GroveCarry.most {
            carry["r\(1_798_500_000_000 + number)"] = [GroveSample.load(.wood, 5)]
        }
        let kept = GroveCarry.settled(carry)
        XCTAssertEqual(kept.count, 5000)
        XCTAssertNotNil(kept["r999"])
        XCTAssertNotNil(kept["r1798500004998"])
        XCTAssertNil(kept["r1798500004999"])
        XCTAssertEqual(GroveCarry.joined(kept, carry), kept)
    }

    func test五千筆的檔在上限內讀加合併在零點二秒內() throws {
        var sheet = GroveSample.sheet()
        var more = sheet
        for number in 0 ..< GroveCarry.most {
            let id = "r\(1_798_500_100_000 + number)"
            let loads = [GroveSample.load(.pigment, 1080), GroveSample.load(.stone, 720)]
            sheet.carry[id] = loads
            more.carry[id] = loads.reversed()
        }
        sheet.carry = GroveCarry.settled(sheet.carry)
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertLessThan(text.utf8.count, Params.cloudTribeBytes)
        let data = Data(text.utf8)
        // 同一台機器上還有別的測試在跑：量三次取最快的，才是這段程式自己花的
        var best = TimeInterval.infinity
        for _ in 0 ..< 3 {
            let begin = Date()
            let read = try XCTUnwrap(TribeWire.sheet(data))
            let both = TribeJoin.merged(read, [more])
            best = min(best, Date().timeIntervalSince(begin))
            XCTAssertEqual(read, sheet)
            XCTAssertEqual(both.carry.count, 5000)
        }
        XCTAssertLessThan(best, 0.2)
    }
}
