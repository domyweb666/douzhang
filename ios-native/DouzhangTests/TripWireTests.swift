@testable import Douzhang
import XCTest

/// 出門紀錄寫成字、從字讀回來。來源不可信：一筆不對只跳過那一筆，整檔不對整檔不讀。
final class TripWireTests: XCTestCase {
    private let base = TribeSample.now

    private func read(_ text: String) -> TripSheet? {
        TripWire.sheet(Data(text.utf8))
    }

    private func sample() -> TripSheet {
        let leg = [LandSpot(x: 1, y: -2), LandSpot(x: 2, y: -2)]
        return TripSheet(
            land: LandSeed(seed: .max, time: base),
            orders: [
                "r1": TripOrder(
                    legs: [[LandSpot(x: 0, y: -1)], leg],
                    gift: TripFind(place: .forest, number: 1),
                    wheel: true
                ),
                "r2": TripOrder(legs: [[LandSpot(x: 6, y: 0)]]),
            ],
            answers: [1: TripAnswer(pick: 0, time: base), 12: TripAnswer(pick: 1, time: base + 9)],
            mixes: ["jam": base + 3, "later": base]
        )
    }

    func test一趟寫成一個字串() {
        XCTAssertEqual(
            sample().orders["r1"].map { TripWire.text($0) },
            "0,-1;1,-2+2,-2|forest-1|w||"
        )
        XCTAssertEqual(sample().orders["r2"].map { TripWire.text($0) }, "6,0||||")
        let good = [
            "0,-1;0,-2;1,-2+2,-2|forest-1|wfs|5|-3,4",
            "6,0||||",
            "0,0|river-8|f|500|",
            "||||",
            "|||10|",
        ]
        for text in good {
            XCTAssertEqual(TripWire.order(text).map { TripWire.text($0) }, text)
        }
    }

    func test不是自己的寫法就不收() {
        let odd = [
            "",
            "0,1",
            "0,1||",
            "0,1|||",
            "0,1|||||",
            "0,1|sea-1|||",
            "0,1||W||",
            "0,1||ww||",
            "0,1||sf||",
            "0,1|||0|",
            "0,1|||05|",
            "0,1|||+5|",
            "0,1|||x|",
            "0,1||||3",
            "0,1||||03,4",
            "01,2||||",
            "+1,2||||",
            "1, 2||||",
            "1||||",
            "1,2,3||||",
            "1,2;||||",
            "1,2+||||",
            "-0,1||||",
        ]
        for text in odd {
            XCTAssertNil(TripWire.order(text), text)
        }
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
        var sheet = TripSheet(land: LandSeed(seed: 1, time: base + 0.25))
        sheet.answers = [1: TripAnswer(pick: 0, time: base + 0.5)]
        sheet.mixes = ["jam": base + 0.75]
        let text = try XCTUnwrap(TripWire.text(sheet))
        XCTAssertFalse(text.contains("."))
        XCTAssertEqual(read(text)?.answers[1]?.time, base)
        XCTAssertEqual(read(text)?.land?.time, base)
        XCTAssertEqual(read(text)?.mixes, ["jam": base])
        sheet.mixes = ["jam": .nan]
        XCTAssertNil(TripWire.text(sheet))
    }

    func test版本太新沒有版本不是物件太大整檔不讀() {
        let orders = #""orders":{"r1":"0,1|river-1|||"}"#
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
        // 內容是對的，只是後面的空白撐過 2 MB
        let good = Data(#"{"v":1,\#(orders)}"#.utf8)
        let room = Params.cloudTripBytes - good.count
        XCTAssertNotNil(TripWire.sheet(good + Data(repeating: 0x20, count: room)))
        XCTAssertNil(TripWire.sheet(good + Data(repeating: 0x20, count: room + 1)))
    }

    func test壞的出門紀錄只跳過那一筆() {
        let long = String(repeating: "r", count: TripRule.orderIdChars + 1)
        let orders = [
            #""r1":"0,1|river-1|||""#,
            #""r2":"0,1|sea-1|||""#,
            #""r3":7"#,
            #""r4":null"#,
            #" "":"0,1||||""#,
            #""\#(long)":"0,1||||""#,
            #""r5":"0,1;0,2||w||""#,
            #""r6":"0,201||||""#,
            #""r7":"0,1;0,1;0,1;0,1;0,1;0,1;0,1;0,1||||""#,
            #""r8":"0,1+0,2+0,3||||""#,
            #""r9":"|river-1|||""#,
            #""s1":"0,1|||501|""#,
            #""s2":"0,1||||0,201""#,
            #""s3":"||||""#,
            #""s4":"0,1||""#,
        ]
        let sheet = read(#"{"v":1,"orders":{\#(orders.joined(separator: ","))}}"#)
        XCTAssertEqual(sheet?.orders.keys.sorted(), ["r1", "r5", "s3"])
        XCTAssertEqual(sheet?.orders["r5"].map { TripWire.text($0) }, "0,1;0,2||w||")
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
        let good = [1: TripAnswer(pick: 0, time: 1000), 11: TripAnswer(pick: 1, time: 1000)]
        XCTAssertEqual(sheet?.answers, good)
    }

    func test壞的地圖當沒有() {
        let odd = [
            "7",
            "{}",
            #"{"seed":-1,"at":0}"#,
            #"{"seed":4294967296,"at":0}"#,
            #"{"seed":1.5,"at":0}"#,
            #"{"seed":1}"#,
            #"{"seed":1,"at":5e12}"#,
        ]
        for land in odd {
            XCTAssertEqual(read(#"{"v":1,"land":\#(land)}"#), TripSheet(), land)
        }
        let good = read(#"{"v":1,"land":{"seed":4294967295,"at":0}}"#)
        XCTAssertEqual(good?.land, LandSeed(seed: .max, time: 0))
    }

    func test不認得的配方留著時刻不對的跳過() {
        let mixes = #"{"jam":1000.5,"later":1000,"wheel":"1000","boat":5e12,"bone":true}"#
        XCTAssertEqual(read(#"{"v":1,"mixes":\#(mixes)}"#)?.mixes, ["jam": 1000, "later": 1000])
        XCTAssertEqual(read(#"{"v":1,"mixes":[]}"#), TripSheet())
    }
}
