@testable import Douzhang
import XCTest

/// 出門的小本子：哪顆怎麼走、往哪走、回答，存成一個小檔。
/// 怎麼排在規則自己的測試，這裡只看什麼時候記、什麼時候不記。
@MainActor
final class TripBookTests: XCTestCase {
    private let suite = "TripBookTests-" + UUID().uuidString
    private let now = TripBookSample.now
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

    private func depart(_ book: TripBook, _ run: FocusRun) {
        book.depart(run, state: Store.blank())
    }

    // MARK: 出門

    func test新的本子是空的地圖抽一次就固定() {
        let fresh = book()
        XCTAssertTrue(fresh.sheet.isEmpty)
        XCTAssertNil(fresh.target)
        XCTAssertTrue(fresh.isSaved)
        XCTAssertEqual(fresh.cloudSheet, TripSheet())
        for _ in 0 ..< 3 {
            XCTAssertEqual(book().draft, fresh.draft)
        }
    }

    func test第一次出門才寫下地圖之後不改() {
        let first = book()
        var run = TripBookSample.run("r1")
        run.startedAt = now + 0.5
        depart(first, run)
        let land = LandSeed(seed: first.draft, time: now)
        XCTAssertEqual(first.sheet.land, land)
        run = TripBookSample.run("r2")
        run.startedAt = now + Moment.minute
        depart(first, run)
        XCTAssertEqual(first.sheet.orders.count, 2)
        XCTAssertEqual(first.sheet.land, land)
        XCTAssertEqual(book().sheet, first.sheet)
    }

    func test別台的地圖先到就用別台的() {
        let first = book()
        let theirs = LandSeed(seed: first.draft ^ 1, time: now + Moment.minute)
        first.take([TripSheet(land: theirs)])
        depart(first, TripBookSample.run("r1"))
        XCTAssertEqual(first.sheet.orders.count, 1)
        XCTAssertEqual(first.sheet.land, theirs)
    }

    func test出發就排好存起來再看到同一顆不重排() {
        let first = book()
        depart(first, TripBookSample.run("r1"))
        let drawn = first.sheet
        XCTAssertEqual(Array(drawn.orders.keys), ["r1"])
        // 重開 app 再看到同一顆，途中還換過要往哪走：還是出發時排的那一趟
        let again = book()
        XCTAssertEqual(again.sheet, drawn)
        for goal in LandSpot.home.around {
            again.aim(goal)
            depart(again, TripBookSample.run("r1"))
        }
        XCTAssertEqual(again.sheet, drawn)
    }

    func test同一個種子排出同一趟() {
        let theirs = TripSheet(land: LandSeed(seed: 7, time: now))
        let made = (0 ..< 2).map { _ -> [String: TripOrder] in
            let trips = TripBook(folder: nil)
            trips.take([theirs])
            var dice = TripBookDice()
            for id in ["r1", "r2", "r3"] {
                trips.depart(TripBookSample.run(id), state: Store.blank(), using: &dice)
            }
            return trips.sheet.orders
        }
        XCTAssertEqual(made[0].count, 3)
        XCTAssertEqual(made[0], made[1])
    }

    func test選的那格只留在這支手機可以改回自己挑() throws {
        let first = book()
        // 家旁邊的一格：一步就到
        let goal = try XCTUnwrap(LandSpot.home.around.last)
        first.aim(goal)
        depart(first, TripBookSample.run("r1"))
        XCTAssertEqual(first.sheet.orders["r1"]?.legs.first?.first, goal)
        XCTAssertEqual(book().target, goal)
        let sent = try XCTUnwrap(first.cloudSheet)
        XCTAssertEqual(sent, TripSheet(land: first.sheet.land, orders: first.sheet.orders))
        first.aim(nil)
        XCTAssertNil(book().target)
    }

    func test測試顆與沒有編號的不記() {
        let first = book()
        var saves = 0
        first.onChange = { saves += 1 }
        for run in [TripBookSample.run("r1", typeId: Machine.devTypeId), TripBookSample.run("")] {
            depart(first, run)
            first.stay(run)
        }
        XCTAssertTrue(first.sheet.isEmpty)
        XCTAssertEqual(saves, 0)
    }

    func test部落關著時開始的那顆之後都不補記下一顆照記() {
        let first = book()
        first.stay(TripBookSample.run("r1"))
        depart(first, TripBookSample.run("r1"))
        XCTAssertTrue(first.sheet.isEmpty)
        // 重開 app 再看到同一顆
        let again = book()
        depart(again, TripBookSample.run("r1"))
        XCTAssertTrue(again.sheet.isEmpty)
        depart(again, TripBookSample.run("r2"))
        let drawn = again.sheet
        XCTAssertEqual(Array(drawn.orders.keys), ["r2"])
        // 出了門才關部落：已經記的不動
        again.stay(TripBookSample.run("r2"))
        XCTAssertEqual(again.sheet, drawn)
    }

    func test答過的不改不認得的不收() {
        let first = book()
        first.answer(0, pick: 0, now: now)
        first.answer(99, pick: 0, now: now)
        first.answer(1, pick: 2, now: now)
        first.answer(1, pick: -1, now: now)
        XCTAssertTrue(first.sheet.isEmpty)
        first.answer(1, pick: 1, now: now + 0.5)
        first.answer(1, pick: 0, now: now + 9)
        XCTAssertEqual(first.sheet.answers, [1: TripAnswer(pick: 1, time: now)])
        XCTAssertEqual(book().sheet, first.sheet)
    }

    // MARK: 檔

    func test讀得懂約好的格式() throws {
        let sheet = TripSheet(orders: ["r1": TripBookSample.order(1)])
        let text = try XCTUnwrap(TripWire.text(sheet))
        let pair = MixRule.pair(.fire, .keep(.jar))
        try write("""
        {"v":1,"sheet":\(text),"draft":4294967295,"target":"3,-1","tried":["\(pair)"],
        "tries":{"key":"r1","left":1},"stayed":"r9"}
        """)
        let loaded = book()
        XCTAssertEqual(loaded.sheet, sheet)
        XCTAssertEqual(loaded.draft, .max)
        XCTAssertEqual(loaded.target, spot)
        XCTAssertTrue(loaded.isTried(.keep(.jar), .fire))
        XCTAssertFalse(loaded.isTried(.keep(.blade), .fire))
        depart(loaded, TripBookSample.run("r9"))
        XCTAssertEqual(loaded.sheet, sheet)
    }

    func test只留在手機的欄位壞了別的照讀() throws {
        try write("""
        {"v":1,"sheet":{"v":1},"draft":-1,"target":"03,1","tried":7,"tries":[],"stayed":3}
        """)
        let loaded = book()
        XCTAssertTrue(loaded.sheet.isEmpty)
        XCTAssertNil(loaded.target)
        XCTAssertNotNil(loaded.cloudSheet)
        XCTAssertEqual(book().draft, loaded.draft)
    }

    func test存不進去留在記憶體不交出要傳的() throws {
        // 資料夾的位置被一個檔佔住：開不了資料夾，寫什麼都不成
        try Data("x".utf8).write(to: folder)
        let stuck = book()
        depart(stuck, TripBookSample.run("r1"))
        XCTAssertEqual(Array(stuck.sheet.orders.keys), ["r1"])
        XCTAssertFalse(stuck.isSaved)
        XCTAssertNil(stuck.cloudSheet)
        try FileManager.default.removeItem(at: folder)
        stuck.aim(spot)
        XCTAssertTrue(stuck.isSaved)
        XCTAssertEqual(stuck.cloudSheet, stuck.sheet)
    }
}

/// 出門測試共用：一顆進行中的、一趟排好的。
enum TripBookSample {
    static let now = Moment.local(2026, 11, 18, 12)

    static func run(_ id: String, typeId: String = "t1") -> FocusRun {
        FocusRun(
            typeId: typeId,
            len: 25,
            startedAt: now,
            endAt: now + 25 * Moment.minute,
            id: id
        )
    }

    /// 往北走一格，抽到河邊的第幾樣。number 不一樣，兩趟就不一樣。
    static func order(_ number: Int) -> TripOrder {
        TripOrder(
            legs: [[LandSpot(x: 0, y: -1)]],
            gift: TripFind(place: .river, number: number)
        )
    }
}

/// 每次都擲出同一串的亂數。
struct TripBookDice: RandomNumberGenerator {
    private var state: UInt64 = 7

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 31)
    }
}
