@testable import Douzhang
import XCTest

/// 出門的小本子帶出門的那一半：別台的合進來、匯入檔帶的、清除。
@MainActor
final class TripBookShareTests: XCTestCase {
    private let suite = "TripBookShareTests-" + UUID().uuidString
    private let now = TripBookSample.now
    private let berry = TripFind(place: .river, tool: .bare, depth: 1)
    private let hound = TripFind(place: .forest, tool: .bare, depth: 1)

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

    private func depart(_ book: TripBook, _ run: FocusRun) {
        book.depart(run, state: Store.blank(), plots: [:], now: now)
    }

    func test別台的有變才換才存() {
        let first = book()
        var saves = 0
        first.onChange = { saves += 1 }
        first.take([])
        first.take([TripSheet()])
        XCTAssertEqual(saves, 0)
        let theirs = TripSheet(orders: ["r1": berry.id])
        first.take([theirs])
        first.take([theirs])
        XCTAssertEqual(saves, 1)
        XCTAssertEqual(first.sheet.orders, theirs.orders)
        XCTAssertEqual(book().sheet, first.sheet)
    }

    func test匯入是合進來不是換掉取消就不動() {
        let first = book()
        depart(first, TripBookSample.run("r1"))
        let incoming = TripSheet(orders: ["r9": hound.id])
        first.hold(incoming)
        XCTAssertEqual(first.sheet.orders, ["r1": berry.id])
        first.dropHeld()
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet.orders, ["r1": berry.id])
        first.hold(nil)
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet.orders, ["r1": berry.id])
        first.hold(incoming)
        first.adoptHeld(now: now)
        XCTAssertEqual(first.sheet.orders, ["r1": berry.id, "r9": hound.id])
    }

    func test清除連只在這支手機的與拿著的一起清() throws {
        let first = book()
        first.stay(TripBookSample.run("r0"))
        depart(first, TripBookSample.run("r1"))
        first.choose(hound)
        first.markSeen(berry)
        first.hold(TripSheet(orders: ["r9": hound.id]))
        first.reset()
        first.adoptHeld(now: now)
        XCTAssertTrue(first.sheet.isEmpty)
        let text = try String(contentsOf: fileURL, encoding: .utf8)
        for left in ["r0", "r1", "r9", "river", "forest"] {
            XCTAssertFalse(text.contains(left), left)
        }
        XCTAssertNil(book().chosen)
        XCTAssertTrue(book().seen.isEmpty)
    }
}
