@testable import Douzhang
import XCTest

/// 出門的小本子：哪顆去哪、回答、擺出來、看過，存成一個小檔，讀不懂當空的。
/// 怎麼抽在 TripPlan 自己的測試，這裡只看什麼時候記、什麼時候不記。
@MainActor
final class TripBookTests: XCTestCase {
    private let suite = "TripBookTests-" + UUID().uuidString
    private let now = TripBookSample.now
    private let berry = TripFind(place: .river, number: 1)
    private let hound = TripFind(place: .forest, number: 1)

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

    private func depart(_ book: TripBook, _ run: FocusRun, _ state: AppState = Store.blank()) {
        book.depart(run, state: state, plots: [:])
    }

    // MARK: 出門

    func test新的本子是空的什麼都沒做不寫檔() {
        let fresh = book()
        XCTAssertTrue(fresh.sheet.isEmpty)
        XCTAssertNil(fresh.chosen)
        XCTAssertTrue(fresh.seen.isEmpty)
        XCTAssertTrue(fresh.isSaved)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func test出發就抽好存起來再看到同一顆不重抽() {
        let first = book()
        depart(first, TripBookSample.run("r1"))
        let drawn = first.sheet
        XCTAssertEqual(Array(drawn.orders.keys), ["r1"])
        // 重開 app 再看到同一顆，途中還換過要去哪：還是出發時抽的那一樣
        let again = book()
        XCTAssertEqual(again.sheet, drawn)
        for place in TripPlace.allCases {
            again.choose(place)
            depart(again, TripBookSample.run("r1"))
        }
        XCTAssertEqual(again.sheet, drawn)
    }

    func test同一個種子抽到同一樣() {
        let made = (0 ..< 2).map { _ -> [String: String] in
            let trips = TripBook(folder: nil)
            var dice = TripDice(seed: 7)
            for id in ["r1", "r2", "r3"] {
                let run = TripBookSample.run(id)
                trips.depart(run, state: Store.blank(), plots: [:], using: &dice)
            }
            return trips.sheet.orders
        }
        XCTAssertEqual(made[0].count, 3)
        XCTAssertEqual(made[0], made[1])
    }

    func test選的地點只留在這支手機可以改回自己挑() {
        let first = book()
        first.choose(.forest)
        depart(first, TripBookSample.run("r1"))
        XCTAssertEqual(first.sheet.orders["r1"]?.hasPrefix("forest-"), true)
        XCTAssertEqual(book().chosen, .forest)
        XCTAssertEqual(first.cloudSheet, TripSheet(orders: first.sheet.orders))
        first.choose(nil)
        XCTAssertNil(book().chosen)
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

    func test全部看完不記出門() {
        let (state, sheet) = TripBookSample.finished()
        let first = book()
        first.take([sheet])
        let before = first.sheet
        XCTAssertEqual(before.orders.count, TripFind.all.count)
        depart(first, TripBookSample.run("next"), state)
        XCTAssertEqual(first.sheet, before)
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

    // MARK: 回答、擺出來、看過

    func test答過的不改不認得的不收() {
        let first = book()
        first.answer(0, pick: 0, now: now)
        first.answer(99, pick: 0, now: now)
        first.answer(1, pick: 2, now: now)
        first.answer(1, pick: -1, now: now)
        XCTAssertTrue(first.sheet.isEmpty)
        first.answer(1, pick: 1, now: now + 0.5)
        first.answer(1, pick: 0, now: now + 9)
        XCTAssertEqual(first.sheet.answers, [1: TripAnswer(pick: 1, at: now)])
        XCTAssertEqual(book().sheet, first.sheet)
    }

    func test擺滿了回false收起來才擺得下() {
        let first = book()
        let items = TripKeep.allCases.map { TripItem.keep($0) }
        for item in items.prefix(TripRule.shelfMax) {
            XCTAssertTrue(first.show(item, now: now))
        }
        let next = items[TripRule.shelfMax]
        XCTAssertFalse(first.show(next, now: now))
        XCTAssertEqual(first.sheet.shelf, items.prefix(TripRule.shelfMax).map(\.id))
        // 已經擺著的再按一次：當作擺好了，不重複
        XCTAssertTrue(first.show(items[0], now: now))
        XCTAssertEqual(first.sheet.shelf.count, TripRule.shelfMax)
        first.hide(items[0], now: now)
        XCTAssertTrue(first.show(next, now: now))
        XCTAssertEqual(first.sheet.shelf.last, next.id)
        XCTAssertEqual(book().sheet, first.sheet)
    }

    /// 匯入換掉番茄之後，擺過的可能對不到番茄、畫不出來：不能佔著位置又收不掉。
    func test畫不出來的不佔位置() {
        let first = book()
        let items = TripKeep.allCases.map { TripItem.keep($0) }
        for item in items.prefix(TripRule.shelfMax) {
            first.show(item, now: now)
        }
        let shown = Array(items.prefix(2))
        XCTAssertTrue(first.show(.find(berry), now: now, shown: shown))
        XCTAssertEqual(first.sheet.shelf, shown.map(\.id) + [berry.id])
    }

    func test擺放的時刻一直往前走時鐘往回調也一樣() {
        let first = book()
        first.show(.find(berry), now: now)
        XCTAssertEqual(first.sheet.shelfAt, now)
        first.show(.find(hound), now: now - Moment.minute)
        XCTAssertEqual(first.sheet.shelfAt, now + 1)
        first.hide(.find(berry), now: now)
        XCTAssertEqual(first.sheet.shelfAt, now + 2)
        // 沒擺著的收不起來，也不算動過
        first.hide(.find(berry), now: now + 9)
        XCTAssertEqual(first.sheet.shelfAt, now + 2)
    }

    func test看過的存得住不帶出門() {
        let first = book()
        first.markSeen(berry)
        XCTAssertEqual(book().seen, [berry])
        XCTAssertEqual(first.cloudSheet, TripSheet())
    }

    // MARK: 檔

    func test讀得懂約好的格式不認得的編號只丟那一個() throws {
        let sheet = try XCTUnwrap(TripWire.text(TripSheet(orders: ["r1": berry.id])))
        try write("""
        {"v":1,"sheet":\(sheet),"chosen":"forest","seen":["river-1","moon-1"]}
        """)
        let loaded = book()
        XCTAssertEqual(loaded.sheet.orders, ["r1": berry.id])
        XCTAssertEqual(loaded.chosen, .forest)
        XCTAssertEqual(loaded.seen, [berry])
    }

    func test壞檔與太新的檔當空的還能接著用() throws {
        for text in ["{壞", "[]", "{}", #"{"v":2,"chosen":"river"}"#, #"{"v":1,"sheet":7}"#] {
            try write(text)
            let loaded = book()
            XCTAssertTrue(loaded.sheet.isEmpty, text)
            XCTAssertNil(loaded.chosen, text)
            depart(loaded, TripBookSample.run("r1"))
            XCTAssertEqual(Array(book().sheet.orders.keys), ["r1"], text)
        }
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
        stuck.markSeen(berry)
        XCTAssertTrue(stuck.isSaved)
        XCTAssertEqual(stuck.cloudSheet, stuck.sheet)
    }
}

/// 出門測試共用：一顆進行中的、全部看完的一份。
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

    /// 每一樣各用一顆 120 分鐘的走到：比最遠的路還長，一顆就到。
    static func finished() -> (state: AppState, sheet: TripSheet) {
        var beans: [Bean] = []
        var sheet = TripSheet()
        for (index, find) in TripFind.all.enumerated() {
            let id = "r\(index)"
            var bean = SyncSample.bean(id, at: now + Double(index) * Moment.minute)
            bean.len = 120
            beans.append(bean)
            sheet.orders[id] = find.id
        }
        return (SyncSample.state(["2026-11-18": DayRecord(beans: beans)]), sheet)
    }
}
