@testable import Douzhang
import XCTest

/// 以前出門紀錄的小本子：存成一個小檔，讀得回來、只留在手機的那幾欄照樣帶著。
@MainActor
final class TripBookTests: XCTestCase {
    private let suite = "TripBookTests-" + UUID().uuidString
    private let spot = LandSpot(x: 3, y: -1)

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TripBook.fileName)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    private func book() -> TripBook {
        TripBook(folder: folder)
    }

    private func write(_ text: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: fileURL)
    }

    func test新的本子是空的地圖抽一次就固定() {
        let fresh = book()
        XCTAssertTrue(fresh.sheet.isEmpty)
        XCTAssertNil(fresh.phone.target)
        XCTAssertTrue(fresh.isSaved)
        XCTAssertEqual(fresh.cloudSheet, TripSheet())
        for _ in 0 ..< 3 {
            XCTAssertEqual(book().phone.draft, fresh.phone.draft)
        }
    }

    // MARK: 檔

    func test讀得懂約好的格式() throws {
        let sheet = TripSheet(orders: ["r1": TripBookSample.order(1)])
        let text = try XCTUnwrap(TripWire.text(sheet))
        let pair = "fire+keep-jar"
        try write("""
        {"v":1,"sheet":\(text),"draft":4294967295,"target":"3,-1","tried":["\(pair)"],
        "tries":{"key":"r1","left":1},"stayed":"r9"}
        """)
        let loaded = book()
        XCTAssertEqual(loaded.sheet, sheet)
        XCTAssertEqual(loaded.phone.draft, .max)
        XCTAssertEqual(loaded.phone.target, spot)
        XCTAssertEqual(loaded.phone.tried, [pair])
        XCTAssertEqual(loaded.phone.tries, TripTries(key: "r1", left: 1))
        XCTAssertEqual(loaded.phone.stayed, "r9")
        // 別台的合進來、整份重寫：只留在手機的那幾欄一個都不掉
        loaded.take([TripSheet(orders: ["r2": TripBookSample.order(2)])])
        let again = book()
        XCTAssertEqual(again.sheet.orders.keys.sorted(), ["r1", "r2"])
        XCTAssertEqual(again.phone, loaded.phone)
    }

    func test只留在手機的欄位壞了別的照讀() throws {
        try write("""
        {"v":1,"sheet":{"v":1},"draft":-1,"target":"03,1","tried":7,"tries":[],"stayed":3}
        """)
        let loaded = book()
        XCTAssertTrue(loaded.sheet.isEmpty)
        XCTAssertNil(loaded.phone.target)
        XCTAssertNotNil(loaded.cloudSheet)
        XCTAssertEqual(book().phone.draft, loaded.phone.draft)
    }

    func test存不進去留在記憶體不交出要傳的() throws {
        // 資料夾的位置被一個檔佔住：開不了資料夾，寫什麼都不成
        try Data("x".utf8).write(to: folder)
        let stuck = book()
        stuck.take([TripSheet(orders: ["r1": TripBookSample.order(1)])])
        XCTAssertEqual(Array(stuck.sheet.orders.keys), ["r1"])
        XCTAssertFalse(stuck.isSaved)
        XCTAssertNil(stuck.cloudSheet)
        try FileManager.default.removeItem(at: folder)
        stuck.take([TripSheet(orders: ["r2": TripBookSample.order(2)])])
        XCTAssertTrue(stuck.isSaved)
        XCTAssertEqual(stuck.cloudSheet, stuck.sheet)
    }
}

/// 出門測試共用：一趟排好的。
enum TripBookSample {
    static let now = Moment.local(2026, 11, 18, 12)

    /// 往北走一格，抽到河邊的第幾樣。number 不一樣，兩趟就不一樣。
    static func order(_ number: Int) -> TripOrder {
        TripOrder(
            legs: [[LandSpot(x: 0, y: -1)]],
            gift: TripFind(place: .river, number: number)
        )
    }
}
