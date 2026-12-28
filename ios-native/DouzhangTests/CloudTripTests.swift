@testable import Douzhang
import XCTest

/// 出門紀錄跟著 iCloud 同步走：真的接頭，iCloud 用本機資料夾扮。只測多出來的那個檔，與它不會拖累番茄。
@MainActor
final class CloudTripTests: XCTestCase {
    private let now = TripBookSample.now
    private let berry = TripBookSample.order(1)
    private let hound = TripBookSample.order(2)

    /// 給這支手機接一本只放記憶體的小本子，照 app 的接法。
    private func trips(for phone: TestPhone) -> TripBook {
        let book = TripBook(folder: nil)
        let link = phone.link
        link.trips = book
        book.onChange = { [weak link] in link?.saved() }
        return book
    }

    private func tripFiles(_ phone: TestPhone) -> [String] {
        phone.drive.written.filter { $0.hasSuffix(TripWire.fileName) }
    }

    func test兩台的紀錄同步後一樣只寫自己的資料夾() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let two = try stage.phone("b")
        let first = trips(for: one)
        let second = trips(for: two)
        first.take([TripSheet(orders: ["r1": berry])])
        second.take([TripSheet(orders: ["r2": hound])])
        await one.turnOn()
        await two.turnOn()
        await one.wakeUp()
        XCTAssertEqual(first.sheet.orders, ["r1": berry, "r2": hound])
        XCTAssertEqual(first.sheet, second.sheet)
        XCTAssertNotNil(stage.text("\(one.device)/trips.json"))
        XCTAssertTrue(one.drive.written.allSatisfy { $0.hasPrefix("\(one.device)/") })
        XCTAssertTrue(two.drive.written.allSatisfy { $0.hasPrefix("\(two.device)/") })
    }

    func test沒出過門不寫變了只多寫那個檔沒變不重寫() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = trips(for: one)
        await one.turnOn()
        XCTAssertFalse(one.drive.written.isEmpty)
        XCTAssertEqual(tripFiles(one), [])
        let before = one.drive.written.count
        book.take([TripSheet(answers: [1: TripAnswer(pick: 0, time: now)])])
        await CloudStage.until("傳上去") { one.drive.written.count > before }
        await CloudStage.moment()
        await one.idle()
        let path = "\(one.device)/trips.json"
        XCTAssertEqual(Array(one.drive.written.dropFirst(before)), [path])
        // 又存了一次、內容沒變：不傳
        book.adopt(book.sheet)
        await one.wakeUp()
        await CloudStage.moment()
        await one.idle()
        XCTAssertEqual(tripFiles(one), [path])
    }

    func test第一次拉完之前不傳() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let book = trips(for: one)
        one.drive.isBroken = true
        await one.turnOn()
        book.take([TripSheet(answers: [1: TripAnswer(pick: 0, time: now)])])
        await CloudStage.moment()
        await one.idle()
        XCTAssertTrue(one.drive.written.isEmpty)
        one.drive.isBroken = false
        await one.wakeUp()
        XCTAssertEqual(tripFiles(one), ["\(one.device)/trips.json"])
    }

    func test沒存進去的不傳() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = try TripBook(folder: stage.blockedFolder())
        one.link.trips = book
        book.take([TripSheet(answers: [1: TripAnswer(pick: 0, time: now)])])
        XCTAssertFalse(book.isSaved)
        await one.turnOn()
        XCTAssertFalse(one.drive.written.isEmpty)
        XCTAssertEqual(tripFiles(one), [])
    }

    func test別台的檔壞了或太新番茄照樣合() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let two = try stage.phone("b", bean: "r2")
        await one.turnOn()
        let path = "\(one.device)/trips.json"
        try stage.put("{壞", at: path)
        let second = trips(for: two)
        await two.turnOn()
        XCTAssertEqual(two.host.ids, ["r1", "r2"])
        try stage.put(#"{"v":2,"mixes":{"jam":0}}"#, at: path)
        await two.wakeUp()
        XCTAssertTrue(second.sheet.isEmpty)
        // 換成讀得懂的：這才合進來
        let good = try XCTUnwrap(TripWire.text(TripSheet(orders: ["r1": berry])))
        try stage.put(good, at: path)
        await two.wakeUp()
        XCTAssertEqual(second.sheet.orders, ["r1": berry])
    }

    /// 別台只讀到出門紀錄（番茄與標籤的檔還沒下載好）：紀錄照合，本機的番茄一筆都不重排。
    func test只有出門紀錄的別台不讓番茄多合一次() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let text = try XCTUnwrap(TripWire.text(TripSheet(orders: ["r1": berry])))
        try stage.put(text, at: "\(SyncSample.other)/trips.json")
        let one = try stage.phone("a")
        let late = SyncSample.bean("r2", at: CloudStage.base + Moment.minute)
        let early = SyncSample.bean("r1", at: CloudStage.base)
        one.host.state = SyncSample.state([CloudStage.day: DayRecord(beans: [late, early])])
        let book = trips(for: one)
        await one.turnOn()
        XCTAssertEqual(book.sheet.orders, ["r1": berry])
        XCTAssertEqual(SyncSample.beans(one.host.state).map(\.id), ["r2", "r1"])
    }

    /// 清除所有資料選了連雲端一起刪：順序照 SettingsWipe，先停同步再清小本子。
    func test清除時手機與雲端的紀錄都沒了() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = trips(for: one)
        book.take([TripSheet(orders: ["r1": berry])])
        await one.turnOn()
        XCTAssertNotNil(stage.text("\(one.device)/trips.json"))
        one.link.wipe(erasing: true)
        book.reset()
        await CloudStage.until("刪完") { !stage.hasCloud }
        await CloudStage.moment()
        await one.idle()
        XCTAssertFalse(stage.hasCloud)
        XCTAssertTrue(book.sheet.isEmpty)
    }

    /// 原檔讀不懂的手機：別台的照合，自己在雲端那份不准蓋掉。
    func test原檔讀不懂的手機不蓋掉雲端那份() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        await one.turnOn()
        let path = "\(one.device)/trips.json"
        let whole = try XCTUnwrap(TripWire.text(TripSheet(orders: ["r1": berry])))
        try stage.put(whole, at: path)
        let folder = stage.root.appendingPathComponent("trips-a")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(TripBook.fileName)
        try Data("{壞".utf8).write(to: url)
        for _ in 0 ..< 2 {
            // 第二輪是重開 app：新檔讀得懂，還是不傳
            let book = TripBook(folder: folder)
            one.link.trips = book
            book.onChange = { [weak link = one.link] in link?.saved() }
            book.take([TripSheet(answers: [1: TripAnswer(pick: 0, time: now)])])
            await one.wakeUp()
            await CloudStage.moment()
            await one.idle()
            XCTAssertEqual(stage.text(path), whole)
            XCTAssertEqual(book.sheet.answers.count, 1)
        }
    }

    // MARK: 路徑、讀法、帳本

    func test只認一字不差的檔名自己的不讀太大的不讀() throws {
        let device = SyncSample.other
        let path = "\(device)/trips.json"
        let place = SyncFiles.Place(device: device, month: nil, isTrips: true)
        XCTAssertEqual(SyncFiles.locate(path), place)
        let odd = ["trips.json", "\(device)/Trips.json", "\(device)/a/trips.json", "x/trips.json"]
        for bad in odd {
            XCTAssertNil(SyncFiles.locate(bad), bad)
        }
        let sheet = TripSheet(orders: ["r1": berry])
        let data = try Data(XCTUnwrap(TripWire.text(sheet)).utf8)
        let piece = SyncFiles.piece(path, data, except: SyncSample.phone)
        XCTAssertEqual(piece, SyncFiles.Remote(device: device, trips: sheet))
        XCTAssertEqual(piece?.isLandOnly, true)
        XCTAssertNil(SyncFiles.piece(path, data, except: device))
        let big = Data(count: Params.cloudTripBytes + 1)
        XCTAssertNil(SyncFiles.piece(path, big, except: SyncSample.phone))
        // 內容放錯位置：標籤檔的位置讀不出出門紀錄
        let tags = "\(device)/tags.json"
        XCTAssertNil(SyncFiles.piece(tags, data, except: SyncSample.phone)?.trips)
    }

    func test番茄的合併不看出門紀錄帳本少了它不算被清空() {
        let device = SyncSample.other
        let state = SyncSample.state(CloudStage.day, SyncSample.bean("r1", at: CloudStage.base))
        let plain = SyncFiles.Remote(device: device)
        let walked = SyncFiles.Remote(device: device, trips: TripSheet(orders: ["r1": berry]))
        XCTAssertEqual(SyncMerge.merged(state, [walked]), SyncMerge.merged(state, [plain]))
        let tags = CloudLedger.tagsPath(device)
        let sent = [
            tags: "a",
            "\(device)/2026-11.json": "b",
            "\(device)/tribe.json": "c",
            "\(device)/trips.json": "d",
        ]
        var book = CloudLedger(device: device, sent: sent)
        book.seen = true
        // 只少一個月份檔與兩個小本子的檔：照舊是意外，補寫就好
        XCTAssertFalse(book.isGone([CloudFile(path: tags, isReady: true)]))
        XCTAssertTrue(book.isGone([]))
    }
}
