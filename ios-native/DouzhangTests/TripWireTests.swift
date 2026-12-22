@testable import Douzhang
import XCTest

/// 出門紀錄寫成字、從字讀回來。來源不可信：一筆不對只跳過那一筆，整檔不對整檔不讀。
final class TripWireTests: XCTestCase {
    private let base = TribeSample.now

    private func read(_ text: String) -> TripSheet? {
        TripWire.sheet(Data(text.utf8))
    }

    private func sample() -> TripSheet {
        TripSheet(
            orders: ["r1": "river-bare-1", "r2": "mountain-jar-2"],
            answers: [1: TripAnswer(pick: 0, at: base), 12: TripAnswer(pick: 1, at: base + 9)],
            shelf: ["keep-riverFlag", "river-bare-1"],
            shelfAt: base + 3
        )
    }

    func test寫出去讀回來一樣雲端檔與備份那一欄() throws {
        let sheet = sample()
        let text = try XCTUnwrap(TripWire.text(sheet))
        XCTAssertEqual(read(text), sheet)
        XCTAssertEqual(TripWire.text(sheet), text)
        XCTAssertTrue(text.contains(#""v":1"#))
        let value = try JSONSerialization.jsonObject(with: Data(text.utf8))
        XCTAssertEqual(TripWire.sheet(value), sheet)
        let empty = try XCTUnwrap(TripWire.text(TripSheet()))
        XCTAssertEqual(read(empty), TripSheet())
    }

    func test小數的時刻寫成整毫秒寫不出去的回nil() throws {
        var sheet = TripSheet(answers: [1: TripAnswer(pick: 0, at: base + 0.5)])
        sheet.shelfAt = base + 0.25
        let text = try XCTUnwrap(TripWire.text(sheet))
        XCTAssertFalse(text.contains("."))
        XCTAssertEqual(read(text)?.answers[1]?.at, base)
        sheet.shelfAt = .nan
        XCTAssertNil(TripWire.text(sheet))
    }

    func test版本太新沒有版本不是物件太大整檔不讀() {
        let orders = #""orders":{"r1":"river-bare-1"}"#
        let bad = [
            #"{"v":2,\#(orders)}"#,
            #"{"v":"1",\#(orders)}"#,
            #"{"v":1.5,\#(orders)}"#,
            #"{\#(orders)}"#,
            "[]",
            "{壞",
            "",
        ]
        for text in bad {
            XCTAssertNil(read(text), text)
        }
        XCTAssertEqual(read(#"{"v":1}"#), TripSheet())
        XCTAssertNil(TripWire.sheet(nil))
        XCTAssertNil(TripWire.sheet("x"))
        // 內容是對的，只是後面的空白撐過 256 KB
        let good = Data(#"{"v":1,\#(orders)}"#.utf8)
        let room = Params.cloudTripBytes - good.count
        XCTAssertNotNil(TripWire.sheet(good + Data(repeating: 0x20, count: room)))
        XCTAssertNil(TripWire.sheet(good + Data(repeating: 0x20, count: room + 1)))
    }

    func test壞的出門紀錄只跳過那一筆() {
        let long = String(repeating: "r", count: TripRule.orderIdChars + 1)
        let orders = [
            #""r1":"river-bare-1""#,
            #""r2":"sea-bare-1""#,
            #""r3":7"#,
            #""r4":null"#,
            #" "":"river-bare-1""#,
            #""\#(long)":"river-bare-1""#,
            #""r5":"forest-blade-2""#,
        ]
        let sheet = read(#"{"v":1,"orders":{\#(orders.joined(separator: ","))}}"#)
        XCTAssertEqual(sheet?.orders, ["r1": "river-bare-1", "r5": "forest-blade-2"])
    }

    func test壞的答案只跳過那一題() {
        let answers = [
            #""1":{"pick":0,"at":1000}"#,
            #""2":{"pick":2,"at":1000}"#,
            #""3":{"pick":-1,"at":1000}"#,
            #""4":{"pick":0.5,"at":1000}"#,
            #""5":{"pick":true,"at":1000}"#,
            #""6":{"pick":0,"at":5e12}"#,
            #""7":{"pick":0,"at":-1}"#,
            #""8":{"pick":0}"#,
            #""9":[]"#,
            #""010":{"pick":0,"at":1000}"#,
            #""11":{"pick":1,"at":1000.5}"#,
            #""13":{"pick":0,"at":1000}"#,
            #""x":{"pick":0,"at":1000}"#,
        ]
        let sheet = read(#"{"v":1,"answers":{\#(answers.joined(separator: ","))}}"#)
        let good = [1: TripAnswer(pick: 0, at: 1000), 11: TripAnswer(pick: 1, at: 1000)]
        XCTAssertEqual(sheet?.answers, good)
    }

    func test擺出來的壞的那一樣跳過沒有時刻整排不要() {
        let shelf = #""shelf":["keep-drum",7,"x","river-bare-1","keep-drum"]"#
        let good = read(#"{"v":1,\#(shelf),"shelfAt":1000}"#)
        XCTAssertEqual(good?.shelf, ["keep-drum", "river-bare-1"])
        XCTAssertEqual(good?.shelfAt, 1000)
        for tail in ["", #","shelfAt":"1000""#, #","shelfAt":1e300"#, #","shelfAt":-5"#] {
            XCTAssertEqual(read(#"{"v":1,\#(shelf)\#(tail)}"#), TripSheet(), tail)
        }
    }
}
