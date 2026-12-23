@testable import Douzhang
import XCTest

/// 部落的小本子：地塊、看過的建議卡與神諭存成一個小檔，讀不懂當空的；開關放 UserDefaults。
/// 第一版的檔只在第一次升級時讀。
@MainActor
final class TribeBookTests: XCTestCase {
    /// 每條測試自己的暫存資料夾與 UserDefaults（一條測試一個新的 XCTestCase）
    private let suite = "TribeBookTests-" + UUID().uuidString
    private let now = Moment.local(2026, 11, 18, 12)
    /// 工作 60 份：夠動工第一棟，不夠蓋好
    private let state = TribeSample.have(["t2": 60])
    private let house = TribeSample.offer("t2", tier: 1)
    private let oldText = """
    {"builtAt":{"t2":[1000,2000],"t1":[3000]},
    "seenCards":["chatter"],"seenOracleWeek":"2026-11-09"}
    """

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    private var oldURL: URL {
        folder.appendingPathComponent(TribeBook.oldFileName)
    }

    private var hasFile: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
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

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func test新的本子是空的開關預設開() {
        let fresh = book()
        XCTAssertTrue(fresh.isOn)
        XCTAssertTrue(fresh.plots.isEmpty)
        XCTAssertFalse(fresh.hasSeenCard(.chatter))
        XCTAssertEqual(fresh.seenOracleWeek, "")
        // 什麼都沒做就不寫檔
        XCTAssertFalse(hasFile)
    }

    func test開關存在UserDefaults() {
        let first = book()
        first.isOn = false
        XCTAssertFalse(book().isOn)
        first.isOn = true
        XCTAssertTrue(book().isOn)
    }

    func test動工送拆都存起來再讀回來() throws {
        let first = book()
        let begun = try first.start(house, at: 3, state: state, now: now).get()
        XCTAssertEqual(begun.moved, 60)
        XCTAssertEqual(book().plots, first.plots)
        XCTAssertEqual(book().plots[3]?.paid, 60)
        // 又專注了 260 分：送到蓋好
        let more = TribeSample.have(["t2": 320])
        let given = try first.give(at: 3, state: more, now: now + Moment.minute).get()
        XCTAssertTrue(given.finished)
        XCTAssertEqual(book().plots[3]?.doneAt, now + Moment.minute)
        let cleared = try first.clear(at: 3, state: more, now: now).get()
        XCTAssertEqual(cleared.moved, 100)
        XCTAssertTrue(book().plots.isEmpty)
    }

    func test第二棟要先在樹上學會學了蓋了都存起來() throws {
        let rich = TribeSample.have(["t2": 500])
        let first = book()
        _ = try first.start(house, at: 0, state: rich, now: now).get()
        let second = TribeSample.offer("t2", tier: 2)
        XCTAssertEqual(first.start(second, at: 1, state: rich, now: now), .failure(.notOffered))
        let key = TreeKey.node(TreeNode(typeId: "t2", branch: .learn, row: 1))
        XCTAssertEqual(try first.light(key, state: rich, now: now).get().paid, ["t2": 50])
        XCTAssertEqual(first.light(key, state: rich, now: now), .failure(.alreadyDone))
        XCTAssertEqual(try first.start(second, at: 1, state: rich, now: now).get().moved, 300)
        // 重開讀回來：地塊與點過的那一顆都在，餘額是 500 − 100 − 50 − 300
        let again = book()
        XCTAssertEqual(again.plots, first.plots)
        XCTAssertEqual(again.tree, first.tree)
        XCTAssertFalse(again.tree.isEmpty)
        XCTAssertEqual(again.shot(rich, now: now).stocks.first { $0.id == "t2" }?.balance, 50)
    }

    func test動作失敗時地塊不變也不寫檔() {
        let first = book()
        let none = first.start(TribeSample.offer("t1", tier: 0), at: 0, state: state, now: now)
        XCTAssertEqual(none, .failure(.short(need: 50)))
        XCTAssertEqual(first.give(at: 0, state: state, now: now), .failure(.nothingHere))
        XCTAssertEqual(first.clear(at: 40, state: state, now: now), .failure(.outOfRange))
        XCTAssertTrue(first.plots.isEmpty)
        XCTAssertFalse(hasFile)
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

    func test只有第一版的檔就升級而且舊檔不動() throws {
        try write(oldText, to: oldURL)
        let before = try Data(contentsOf: oldURL)
        let upgraded = book()
        XCTAssertEqual(upgraded.plots.keys.sorted(), [0, 1, 2])
        XCTAssertEqual(upgraded.plots[0]?.typeId, "t1")
        XCTAssertEqual(upgraded.plots[2]?.tier, 2)
        XCTAssertEqual(upgraded.plots[2]?.paid, 300)
        XCTAssertEqual(upgraded.plots[2]?.doneAt, 2000)
        XCTAssertTrue(upgraded.hasSeenCard(.chatter))
        XCTAssertEqual(upgraded.seenOracleWeek, "2026-11-09")
        // 當場存了新版；舊檔一個字都沒變
        XCTAssertTrue(hasFile)
        XCTAssertEqual(try Data(contentsOf: oldURL), before)
    }

    func test新版的檔在了就不再看第一版() throws {
        try write(oldText, to: oldURL)
        let upgraded = book().plots
        try write(#"{"builtAt":{"t5":[5000,6000,7000]}}"#, to: oldURL)
        XCTAssertEqual(book().plots, upgraded)
        // 新版是空的也一樣：拆光之後不會又升級出舊的
        let first = book()
        for plot in [2, 1, 0] {
            first.clear(at: plot, state: state, now: now)
        }
        XCTAssertTrue(first.plots.isEmpty)
        XCTAssertTrue(book().plots.isEmpty)
    }

    func test新版壞檔當空的之後照樣存得進去() throws {
        try write(oldText, to: oldURL)
        try write("這不是 JSON {", to: fileURL)
        let broken = book()
        // 壞了也不回頭看第一版
        XCTAssertTrue(broken.plots.isEmpty)
        XCTAssertFalse(broken.hasSeenCard(.chatter))
        broken.start(house, at: 0, state: state, now: now)
        XCTAssertEqual(book().plots[0]?.paid, 60)
    }

    func test少了欄位或多了不認得的欄位照樣讀讀進來先清理() throws {
        let text = """
        {"plots":{"3":{"typeId":"t2","tier":1,"paid":60,"startedAt":1000,"extra":1},
        "40":{"typeId":"t2","tier":0,"paid":50,"startedAt":1000},
        "4":{"typeId":"t3","tier":0,"paid":50,"startedAt":1000}},
        "later":true,"seenCards":["ghost"]}
        """
        try write(text, to: fileURL)
        let loaded = book()
        // 範圍外的那一塊丟掉；小東西付滿了補上蓋好的時刻；不認得的精怪丟掉
        XCTAssertEqual(loaded.plots.keys.sorted(), [3, 4])
        XCTAssertEqual(loaded.plots[3]?.paid, 60)
        XCTAssertNil(loaded.plots[3]?.doneAt)
        XCTAssertEqual(loaded.plots[4]?.doneAt, 1000)
        XCTAssertEqual(loaded.seenOracleWeek, "")
        XCTAssertFalse(loaded.hasSeenCard(.chatter))
    }

    func test存檔的格式() throws {
        book().start(house, at: 7, state: state, now: now)
        let data = try Data(contentsOf: fileURL)
        let saved = try JSONDecoder().decode(TribeSaved.self, from: data)
        XCTAssertEqual(saved.version, 3)
        XCTAssertEqual(saved.plots.keys.sorted(), [7])
        // 版本欄在檔裡叫 v，地塊的鍵是字串（make_state.py 照這個寫）
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["v"] as? Int, 3)
        let plots = try XCTUnwrap(object["plots"] as? [String: Any])
        let plot = try XCTUnwrap(plots["7"] as? [String: Any])
        XCTAssertEqual(plot["typeId"] as? String, "t2")
        XCTAssertEqual(plot["paid"] as? Int, 60)
        XCTAssertNil(plot["doneAt"])
    }

    func test清除之後是空的開關不動第一版的檔也刪掉() throws {
        try write(oldText, to: oldURL)
        let first = book()
        first.isOn = false
        first.markCardSeen(.knocker)
        XCTAssertFalse(first.plots.isEmpty)
        first.reset()
        XCTAssertTrue(first.plots.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: oldURL.path))
        // 重開不會再升級出東西
        let again = book()
        XCTAssertTrue(again.plots.isEmpty)
        XCTAssertFalse(again.hasSeenCard(.chatter))
        XCTAssertFalse(again.hasSeenCard(.knocker))
        XCTAssertEqual(again.seenOracleWeek, "")
        XCTAssertFalse(again.isOn)
    }

    func test不給資料夾就只放在記憶體() {
        let loose = TribeBook(folder: nil, defaults: nil)
        XCTAssertTrue(loose.plots.isEmpty)
        loose.start(house, at: 0, state: state, now: now)
        loose.isOn = false
        XCTAssertEqual(loose.plots[0]?.paid, 60)
        XCTAssertFalse(loose.isOn)
        loose.reset()
        XCTAssertTrue(loose.plots.isEmpty)
        XCTAssertTrue(TribeBook(folder: nil, defaults: nil).isOn)
    }
}
