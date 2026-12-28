@testable import Douzhang
import XCTest

/// 出門的小本子帶出門的那一半：別台的合進來、匯入檔帶的、清除、讀不懂的原檔。
@MainActor
final class TripBookShareTests: XCTestCase {
    private let suite = "TripBookShareTests-" + UUID().uuidString
    private let now = Moment.local(2026, 11, 18, 12)
    private let mine = TripSheet(orders: ["r1": TripBookSample.order(1)])
    private let theirs = TripSheet(orders: ["r9": TripBookSample.order(2)])

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TripBook.fileName)
    }

    private var copyURL: URL {
        folder.appendingPathComponent(TripFile.copyName(1))
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    private func book() -> TripBook {
        TripBook(folder: folder)
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func test別台的有變才換才存() {
        let first = book()
        var saves = 0
        first.onChange = { saves += 1 }
        first.take([])
        first.take([TripSheet()])
        XCTAssertEqual(saves, 0)
        first.take([theirs])
        first.take([theirs])
        XCTAssertEqual(saves, 1)
        XCTAssertEqual(first.sheet, theirs)
        XCTAssertEqual(book().sheet, first.sheet)
    }

    func test匯入是合進來不是換掉取消就不動() {
        let first = book()
        first.take([mine])
        first.hold(theirs)
        XCTAssertEqual(first.sheet, mine)
        first.dropHeld()
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet, mine)
        first.hold(nil)
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet, mine)
        first.hold(theirs)
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet.orders.keys.sorted(), ["r1", "r9"])
    }

    func test清除連只在這支手機的與拿著的一起清地圖換一張() throws {
        try write("{壞 r7", to: copyURL)
        let sheet = TripSheet(orders: ["r1": TripBookSample.order(1)])
        let kept = try XCTUnwrap(TripWire.text(sheet))
        try write("""
        {"v":1,"sheet":\(kept),"draft":5,"target":"4,-3","stayed":"r0"}
        """, to: fileURL)
        let first = book()
        first.hold(theirs)
        let old = first.phone.draft
        first.reset()
        first.adoptHeld(now: now)
        XCTAssertTrue(first.sheet.isEmpty)
        XCTAssertNil(first.phone.target)
        // 四十億分之一的機會抽到同一張
        XCTAssertNotEqual(first.phone.draft, old)
        let text = try String(contentsOf: fileURL, encoding: .utf8)
        for left in ["r0", "r1", "r9", "4,-3"] {
            XCTAssertFalse(text.contains(left), left)
        }
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertEqual(names, [TripBook.fileName])
        XCTAssertEqual(first.cloudSheet, TripSheet())
        XCTAssertEqual(book().phone.draft, first.phone.draft)
    }

    /// 4,000 趟都走滿七步、每步順水，再加 4,000 筆花費：還在大小上限裡，不然別台會整份不讀。
    func test寫滿了也不超過大小上限() throws {
        let leg = [LandSpot(x: -16, y: -16), LandSpot(x: -15, y: -16)]
        let gift = TripFind(place: .mountain, number: 8)
        let order = TripOrder(
            legs: Array(repeating: leg, count: LandRule.legsMax),
            gift: gift,
            wheel: true,
            isNear: true,
            hasFood: true,
            haul: CrewRule.haulMax,
            team: leg[0]
        )
        let parts = Dictionary(uniqueKeysWithValues: (1 ... 5).map { ("t\($0)", 100) })
        var sheet = TripSheet(land: LandSeed(seed: .max, time: now))
        for index in 0 ..< TripRule.ordersMax {
            sheet.orders[Store.recordId(now + Double(index) * Moment.minute)] = order
        }
        for number in 0 ..< TripRule.buysMax {
            let key = TripBuyKey.guest(number).text
            sheet.buys[key] = TripBuy(parts: parts, time: now, spot: leg[0])
        }
        let text = try XCTUnwrap(TripWire.text(sheet))
        XCTAssertLessThanOrEqual(text.utf8.count, Params.cloudTripBytes)
    }

    // MARK: 讀不懂的原檔

    func test壞檔與太新的檔另存一份不傳還能接著用() throws {
        let odd = ["", "{壞", "[]", "{}", #"{"v":2}"#, #"{"v":1,"sheet":7}"#]
            + [#"{"v":1,"sheet":{"v":2}}"#]
        for text in odd {
            try write(text, to: fileURL)
            let loaded = book()
            XCTAssertTrue(loaded.sheet.isEmpty, text)
            XCTAssertNil(loaded.cloudSheet, text)
            XCTAssertEqual(try String(contentsOf: copyURL, encoding: .utf8), text)
            loaded.take([mine])
            XCTAssertTrue(loaded.isSaved, text)
            // 重開之後新檔讀得懂了，但手上還是不完整的：一樣不傳
            let again = book()
            XCTAssertEqual(again.sheet, mine, text)
            XCTAssertNil(again.cloudSheet, text)
            try FileManager.default.removeItem(at: folder)
        }
    }

    func test另存的那份後來讀得懂就合回來() throws {
        let first = book()
        first.take([mine])
        // 那時候讀不到（手機還鎖著），其實是好的
        try FileManager.default.moveItem(at: fileURL, to: copyURL)
        try write("{壞", to: fileURL)
        let again = book()
        XCTAssertEqual(again.sheet, mine)
        // 好的那份合完就刪，壞的那份還在：先不傳
        XCTAssertNil(again.cloudSheet)
        XCTAssertEqual(book().sheet, mine)
        for slot in 1 ... 2 {
            let url = folder.appendingPathComponent(TripFile.copyName(slot))
            if FileManager.default.fileExists(atPath: url.path) {
                XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "{壞")
                try FileManager.default.removeItem(at: url)
            }
        }
        XCTAssertEqual(book().cloudSheet, mine)
    }

    func test沒地方另存就不蓋掉原檔() throws {
        try write("{壞", to: fileURL)
        for slot in 1 ... 9 {
            try write("{壞", to: folder.appendingPathComponent(TripFile.copyName(slot)))
        }
        let stuck = book()
        stuck.take([mine])
        XCTAssertFalse(stuck.isSaved)
        XCTAssertNil(stuck.cloudSheet)
        XCTAssertEqual(try String(contentsOf: fileURL, encoding: .utf8), "{壞")
    }
}
