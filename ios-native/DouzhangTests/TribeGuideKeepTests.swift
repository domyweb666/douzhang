@testable import Douzhang
import XCTest

/// 第一樣付 25 份的小東西走過每一條路都還在：存檔重讀、清理、備份、iCloud、舊檔。
/// 每一條都叫真的那個函式，最後看份數與倉庫的餘額有沒有變。
@MainActor
final class TribeGuideKeepTests: XCTestCase {
    private let suite = "TribeGuideKeepTests-" + UUID().uuidString
    private let now = GuideSample.now
    private let state = TribeSample.have(["t1": 25])
    private let offer = TribeSample.offer("t1", tier: 0)

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: nil)
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    /// 付 25、記下 25、倉庫剩 0。
    private func check(_ book: TribeBook, at plot: Int = 3, line: UInt = #line) {
        XCTAssertEqual(book.plots.keys.sorted(), [plot], line: line)
        XCTAssertEqual(book.plots[plot]?.paid, 25, line: line)
        XCTAssertEqual(book.plots[plot].flatMap { TribeLand.price($0) }, 25, line: line)
        let shot = book.shot(state, now: now)
        XCTAssertEqual(GuideSample.balance(shot), 0, line: line)
        XCTAssertEqual(TribeSample.built(shot.plots[plot])?.isDone, true, line: line)
    }

    func test動工存檔重開還在() throws {
        let first = book()
        let done = try first.start(offer, at: 3, state: state, now: now).get()
        XCTAssertEqual(done.moved, 25)
        XCTAssertTrue(done.finished)
        check(first)
        let again = book()
        check(again)
        XCTAssertEqual(again.sheet, first.sheet)
        XCTAssertEqual(again.shot(state, now: now).step, first.shot(state, now: now).step)
    }

    func test一份與六十份也存得住() throws {
        for (minutes, paid) in [(1, 1), (60, 50)] {
            let rich = TribeSample.have(["t1": minutes])
            let first = book()
            XCTAssertEqual(try first.start(offer, at: 0, state: rich, now: now).get().moved, paid)
            let again = book()
            XCTAssertEqual(again.plots[0]?.paid, paid)
            // 付多少寫在 parts，價錢那一欄不用了
            XCTAssertEqual(again.plots[0]?.parts, ["grain": paid])
            XCTAssertNil(again.plots[0]?.cost)
            XCTAssertEqual(GuideSample.balance(again.shot(rich, now: now)), minutes - paid)
            try FileManager.default.removeItem(at: folder)
        }
    }

    func test清理與合併整理都不動() {
        let plots = [3: GuideSample.first(25)]
        XCTAssertEqual(TribeLand.clean(plots), plots)
        XCTAssertEqual(TribeLand.clean([3: GuideSample.first(1)]), [3: GuideSample.first(1)])
        let sheet = TribeSheet(plots: plots, marks: [3: now])
        XCTAssertEqual(TribeJoin.settled(sheet), sheet)
        XCTAssertEqual(TribeJoin.merged(sheet, [TribeSheet()]), sheet)
        XCTAssertEqual(TribeJoin.merged(TribeSheet(), [sheet]), sheet)
    }

    func test雲端檔寫出去讀回來一樣() throws {
        let sheet = TribeSheet(plots: [3: GuideSample.first(25)], marks: [3: now])
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertEqual(TribeWire.sheet(Data(text.utf8)), sheet)
    }

    func test備份匯出再匯入到另一支手機() throws {
        let first = book()
        _ = try first.start(offer, at: 3, state: state, now: now).get()
        let plain = try StateEncoding.text(state)
        let text = BackupTribe.spliced(plain, sheet: first.sheet)
        let other = TribeBook(folder: nil, defaults: nil)
        other.hold(BackupTribe.sheet(in: text))
        other.adoptHeld(now: now + Moment.minute)
        check(other)
        XCTAssertEqual(try StateDecoding.parseBackup(text), try StateDecoding.parseBackup(plain))
    }

    func test兩台同步來回都還在拆掉也跟著拆() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let two = try stage.phone("b")
        let books = [one, two].map { phone -> TribeBook in
            let book = TribeBook(folder: nil, defaults: nil)
            let link = phone.link
            link.tribe = book
            book.onChange = { [weak link] in link?.saved() }
            return book
        }
        _ = try books[0].start(offer, at: 3, state: state, now: now).get()
        await one.turnOn()
        await two.turnOn()
        await one.wakeUp()
        await two.wakeUp()
        check(books[0])
        check(books[1])
        XCTAssertEqual(books[0].sheet, books[1].sheet)
        // 另一台拆掉：退 25 份，兩台都不再有新手的價錢
        let later = now + Moment.minute
        XCTAssertEqual(try books[1].clear(at: 3, state: state, now: later).get().moved, 25)
        await two.wakeUp()
        await one.wakeUp()
        for book in books {
            let shot = book.shot(state, now: later)
            XCTAssertTrue(book.plots.isEmpty)
            XCTAssertNil(shot.step)
            XCTAssertEqual(GuideSample.balance(shot), 25)
            XCTAssertEqual(GuideSample.small(shot)?.cost, 50)
        }
    }

    func test沒有時刻與樹那幾欄的舊檔讀得進來() throws {
        try write(
            #"{"v":2,"plots":{"3":{"typeId":"t1","tier":0,"paid":25,"startedAt":1000,"#
                + #""doneAt":1000,"cost":25}}}"#,
            to: fileURL
        )
        let loaded = book()
        check(loaded)
        XCTAssertEqual(loaded.marks, [3: 1000])
        // 之後存成新版再讀一次
        loaded.markCardSeen(.chatter)
        check(book())
    }

    func test第一版的檔升級之後不算新手() throws {
        let url = folder.appendingPathComponent(TribeBook.oldFileName)
        try write(#"{"builtAt":{"t1":[1000]}}"#, to: url)
        let shot = book().shot(TribeSample.have(["t1": 125]), now: now)
        XCTAssertNil(shot.step)
        XCTAssertEqual(TribeSample.built(shot.plots[0])?.paid, 100)
        XCTAssertEqual(GuideSample.balance(shot), 25)
        // 農田蓋好了：麥田 30 份，不是新手的價錢
        XCTAssertEqual(GuideSample.small(shot)?.cost, 30)
    }

    func test原檔讀不懂的手機不當成新手() throws {
        try write("{壞", to: fileURL)
        let loaded = book()
        XCTAssertTrue(loaded.sheet.isEmpty)
        XCTAssertNil(loaded.guideMarks)
        let shot = loaded.shot(state, now: now)
        XCTAssertNil(shot.step)
        XCTAssertEqual(GuideSample.small(shot)?.cost, 50)
        XCTAssertEqual(
            loaded.start(offer, at: 0, state: state, now: now),
            .failure(.short(need: 25))
        )
        // 沒有檔的全新安裝才是
        XCTAssertEqual(TribeBook(folder: nil, defaults: nil).guideMarks, [:])
    }

    // MARK: 壞的價錢、拆掉

    func test零負數五十一非整數的價錢照舊不收() throws {
        func read(_ cost: String, paid: Int) throws -> TribeSheet {
            let plot = #"{"typeId":"t1","tier":0,"paid":\#(paid),"startedAt":1000,"cost":\#(cost)}"#
            let text = #"{"v":3,"plots":{"0":\#(plot)}}"#
            return try XCTUnwrap(TribeWire.sheet(Data(text.utf8)))
        }
        for bad in ["0", "-3", "51", "25.5", #""25""#] {
            // 付滿 50 份的照原價留著；只付 25 份的對不上原價，整塊不收
            XCTAssertNil(try read(bad, paid: 50).plots[0]?.cost, bad)
            XCTAssertEqual(try read(bad, paid: 50).plots[0]?.paid, 50, bad)
            XCTAssertTrue(try read(bad, paid: 25).plots.isEmpty, bad)
        }
        XCTAssertEqual(try read("25", paid: 25).plots[0]?.cost, 25)
        // 記 25 卻寫付了 40：夾到 25，不會多退
        XCTAssertEqual(try read("25", paid: 40).plots[0]?.paid, 25)
        var zero = GuideSample.first(25)
        for cost in [0, -3, 51] {
            zero.cost = cost
            XCTAssertTrue(TribeLand.clean([0: zero]).isEmpty, "\(cost)")
        }
    }

    func test拆掉退實付的再蓋是五十() throws {
        let first = book()
        _ = try first.start(offer, at: 3, state: state, now: now).get()
        XCTAssertEqual(try first.clear(at: 3, state: state, now: now).get().moved, 25)
        XCTAssertEqual(GuideSample.balance(first.shot(state, now: now)), 25)
        // 換一塊地、重開都一樣：只便宜那一次
        for shelf in [first, book()] {
            XCTAssertNil(shelf.shot(state, now: now).step)
            XCTAssertEqual(
                shelf.start(offer, at: 5, state: state, now: now),
                .failure(.short(need: 25))
            )
        }
        let rich = TribeSample.have(["t1": 60])
        XCTAssertEqual(try first.start(offer, at: 5, state: rich, now: now).get().moved, 50)
        XCTAssertNil(first.plots[5]?.cost)
        XCTAssertEqual(GuideSample.balance(first.shot(rich, now: now)), 10)
    }
}
