@testable import Douzhang
import XCTest

/// 部落的小本子：蓋了幾棟、看過的建議卡與神諭存成一個小檔，讀不懂當空的；開關放 UserDefaults。
@MainActor
final class TribeBookTests: XCTestCase {
    /// 每條測試自己的暫存資料夾與 UserDefaults（一條測試一個新的 XCTestCase）
    private let suite = "TribeBookTests-" + UUID().uuidString
    private let now = Moment.local(2026, 11, 18, 12)

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: UserDefaults(suiteName: suite))
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    func test新的本子是空的開關預設開() {
        let fresh = book()
        XCTAssertTrue(fresh.isOn)
        XCTAssertTrue(fresh.built.isEmpty)
        XCTAssertTrue(fresh.builtAt.isEmpty)
        XCTAssertFalse(fresh.hasSeenCard(.chatter))
        XCTAssertEqual(fresh.seenOracleWeek, "")
        // 什麼都沒做就不寫檔
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func test開關存在UserDefaults() {
        let first = book()
        first.isOn = false
        XCTAssertFalse(book().isOn)
        first.isOn = true
        XCTAssertTrue(book().isOn)
    }

    func test蓋了存起來再讀回來() {
        let first = book()
        first.build("t1", now: now)
        first.build("t1", now: now + Moment.minute)
        first.build("c1", now: now)
        let again = book()
        XCTAssertEqual(again.built, ["t1": 2, "c1": 1])
        XCTAssertEqual(again.builtAt["t1"], [now, now + Moment.minute])
    }

    func test一條線最多三棟() {
        let first = book()
        for step in 0 ..< 5 {
            first.build("t1", now: now + Double(step) * Moment.minute)
        }
        XCTAssertEqual(first.built["t1"], 3)
        XCTAssertEqual(book().builtAt["t1"]?.count, 3)
    }

    func test照那條線的狀態蓋不能蓋就不動() {
        let first = book()
        let state = TribeSample.daily(1, len: 300)
        let ready = TribeSample.line(state, "t1")
        let short = TribeSample.line(state, "t2")
        if let ready, let short {
            first.build(short, now: now)
            first.build(ready, now: now)
        }
        XCTAssertEqual(first.built, ["t1": 1])
    }

    func test看過的建議卡與神諭() {
        let first = book()
        let oracle = TribeOracle(weekKey: "2026-11-09", minutes: 100)
        XCTAssertTrue(first.isOracleNew(oracle))
        XCTAssertFalse(first.isOracleNew(nil))
        first.markOracleSeen(oracle.weekKey)
        first.markCardSeen(.knocker)
        let again = book()
        XCTAssertFalse(again.isOracleNew(oracle))
        XCTAssertTrue(again.hasSeenCard(.knocker))
        XCTAssertFalse(again.hasSeenCard(.chatter))
        var next = oracle
        next.weekKey = "2026-11-16"
        XCTAssertTrue(again.isOracleNew(next))
    }

    func test壞檔當空的之後照樣能蓋() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("這不是 JSON {".utf8).write(to: fileURL)
        let broken = book()
        XCTAssertTrue(broken.built.isEmpty)
        broken.build("t2", now: now)
        XCTAssertEqual(book().built, ["t2": 1])
    }

    func test少了欄位或多了不認得的欄位照樣讀() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let text = #"{"builtAt":{"t3":[1000,2000,3000,4000]},"later":true,"seenCards":["ghost"]}"#
        try Data(text.utf8).write(to: fileURL)
        let loaded = book()
        // 多出來的第四棟不算；不認得的精怪丟掉
        XCTAssertEqual(loaded.built, ["t3": 3])
        XCTAssertEqual(loaded.seenOracleWeek, "")
        XCTAssertFalse(loaded.hasSeenCard(.chatter))
    }

    func test清除之後是空的開關不動() {
        let first = book()
        first.isOn = false
        first.build("t1", now: now)
        first.markCardSeen(.chatter)
        first.reset()
        let again = book()
        XCTAssertTrue(again.built.isEmpty)
        XCTAssertFalse(again.hasSeenCard(.chatter))
        XCTAssertFalse(again.isOn)
    }

    func test不給資料夾就只放在記憶體() {
        let loose = TribeBook(folder: nil, defaults: nil)
        loose.build("t1", now: now)
        loose.isOn = false
        XCTAssertEqual(loose.built, ["t1": 1])
        XCTAssertFalse(loose.isOn)
        XCTAssertTrue(TribeBook(folder: nil, defaults: nil).isOn)
    }
}
