@testable import Douzhang
import XCTest

/// 手機上的擺法檔讀不懂時（壞了、被截斷、版本比這個 app 新）：原檔不蓋掉、搬到旁邊留著，
/// 這支手機先不往 iCloud 傳；另存的讀得懂了才合回來、恢復傳。做法照出門紀錄（TripBookShareTests）。
@MainActor
final class TribeFileTests: XCTestCase {
    private let suite = "TribeFileTests-" + UUID().uuidString
    private let now = TribeSample.now
    /// 石頭 500、木材 40：夠蓋好鍛造那條線的第一棟
    private let rich = TribeSample.have(["t2": 500, "t4": 40])
    private let house = TribeSample.offer("t2", tier: 1)
    private let learn = TreeNode(typeId: "t2", branch: .learn, row: 1)
    private let good = """
    {"v":3,"plots":{"3":{"typeId":"t3","tier":1,"paid":60,"startedAt":1000}},
    "marks":{"3":1000},"nodes":{"tech:0:t2":{"parts":{"t2":40},"time":1000}}}
    """

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    private var copyURL: URL {
        aside(1)
    }

    /// 壞掉的、空的、不是物件的、寫到一半斷掉的、比這個 app 新的、欄位型別不對的
    private var odd: [String] {
        let cut = String(good.prefix(good.count / 2))
        return ["", "這不是 JSON {", "[]", cut, #"{"v":5,"plots":{}}"#, #"{"v":3,"plots":7}"#]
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

    /// 別台帶來的一顆：以前學過第二棟的蓋法。
    private func teach(_ book: TribeBook) {
        var next = book.sheet
        next.tree = TreeSample.log([TreeKey.node(learn)])
        book.adopt(next)
    }

    private func aside(_ slot: Int) -> URL {
        folder.appendingPathComponent(TribeFile.copyName(slot))
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    private func text(at url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    /// 資料夾裡現在有哪些檔。
    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    // MARK: 讀不懂

    func test讀不懂的檔當空的不傳原檔一個字都不動() throws {
        for bad in odd {
            try write(bad, to: fileURL)
            let loaded = book()
            XCTAssertTrue(loaded.sheet.isEmpty, bad)
            XCTAssertNil(loaded.cloudSheet, bad)
            // 重開幾次都一樣：沒有東西要寫就不碰它
            XCTAssertNil(book().cloudSheet, bad)
            XCTAssertEqual(try text(at: fileURL), bad)
            XCTAssertEqual(try names(), [TribeBook.fileName], bad)
            try FileManager.default.removeItem(at: folder)
        }
    }

    func test讀不懂之後蓋了樹也變了原檔先搬到旁邊還是不傳() throws {
        for bad in odd {
            try write(bad, to: fileURL)
            let loaded = book()
            _ = try loaded.start(house, at: 0, state: rich, now: now).get()
            XCTAssertTrue(loaded.isSaved, bad)
            XCTAssertEqual(try text(at: copyURL), bad)
            XCTAssertNil(loaded.cloudSheet, bad)
            teach(loaded)
            XCTAssertNil(loaded.cloudSheet, bad)
            // 重開之後新檔讀得懂、動過的都在，但手上還是不完整的：一樣不傳
            let again = book()
            XCTAssertEqual(again.sheet, loaded.sheet, bad)
            XCTAssertEqual(again.plots.keys.sorted(), [0], bad)
            XCTAssertEqual(again.tree.nodes.keys.sorted(), ["learn:1:t2"], bad)
            XCTAssertNil(again.cloudSheet, bad)
            // 只搬一次：之後每次存檔不再多一份
            XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.copyName(1)].sorted(), bad)
            XCTAssertEqual(try text(at: copyURL), bad)
            try FileManager.default.removeItem(at: folder)
        }
    }

    func test別台的擺法照合合進來也是先搬再寫() throws {
        try write("這不是 JSON {", to: fileURL)
        let loaded = book()
        let small = TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: now, doneAt: now)
        let theirs = TribeSheet(plots: [7: small], marks: [7: now])
        loaded.take([theirs])
        XCTAssertEqual(loaded.plots, [7: small])
        XCTAssertTrue(loaded.isSaved)
        XCTAssertEqual(try text(at: copyURL), "這不是 JSON {")
        XCTAssertNil(loaded.cloudSheet)
    }

    // MARK: 不算讀不懂

    func test全新安裝沒有檔照常存照常傳() throws {
        let fresh = book()
        XCTAssertEqual(fresh.cloudSheet, TribeSheet())
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path))
        _ = try fresh.start(house, at: 0, state: rich, now: now).get()
        teach(fresh)
        XCTAssertTrue(fresh.isSaved)
        XCTAssertEqual(fresh.cloudSheet, fresh.sheet)
        XCTAssertEqual(try names(), [TribeBook.fileName])
        XCTAssertEqual(book().cloudSheet, fresh.sheet)
    }

    func test檔裡幾筆壞掉的照讀照傳不另存() throws {
        let mixed = """
        {"v":3,"plots":{"3":{"typeId":"t2","tier":1,"paid":60,"startedAt":1000},
        "40":{"typeId":"t2","tier":0,"paid":50,"startedAt":1000}},
        "nodes":{"tech:0:t2":{"parts":{"t2":40},"time":1000},"learn:1:t2":"壞的"},
        "swaps":7,"seenCards":["ghost"],"later":true}
        """
        try write(mixed, to: fileURL)
        let loaded = book()
        // 範圍外的地、寫壞的那一顆、整欄不是字典的換物資、不認得的精怪：各丟各的
        XCTAssertEqual(loaded.plots.keys.sorted(), [3])
        XCTAssertEqual(loaded.tree.nodes.keys.sorted(), ["tech:0:t2"])
        XCTAssertTrue(loaded.tree.swaps.isEmpty)
        XCTAssertEqual(loaded.cloudSheet, loaded.sheet)
        XCTAssertEqual(try text(at: fileURL), mixed)
        loaded.markCardSeen(.chatter)
        XCTAssertTrue(loaded.isSaved)
        // 第一次寫成第 4 版：原檔抄了一份，不是另存的讀不懂
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(book().cloudSheet, loaded.sheet)
    }

    func test沒有版本與舊版本的檔照讀() throws {
        for old in [#"{}"#, #"{"plots":{}}"#, #"{"v":1}"#, #"{"v":2,"marks":{"3":1000}}"#] {
            try write(old, to: fileURL)
            let loaded = book()
            XCTAssertTrue(loaded.plots.isEmpty, old)
            XCTAssertNotNil(loaded.cloudSheet, old)
            // 第 4 版以前的檔打開就抄一份（那一份是最早的，之後不蓋）
            XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted(), old)
        }
    }

    // MARK: 另存的那幾份

    func test另存的那份後來讀得懂就合回來恢復傳() throws {
        try write(good, to: copyURL)
        try write("{壞", to: fileURL)
        let again = book()
        XCTAssertEqual(again.plots[3]?.paid, 60)
        XCTAssertEqual(again.marks, [3: 1000])
        XCTAssertEqual(again.tree.nodes.keys.sorted(), ["tech:0:t2"])
        let whole = again.sheet
        // 好的那份（第 3 版）合完收成升版前的原檔，壞的那份搬到旁邊還在：先不傳
        XCTAssertNil(again.cloudSheet)
        let kept = [TribeBook.fileName, TribeFile.copyName(2), TribeFile.backupName]
        XCTAssertEqual(try names(), kept.sorted())
        XCTAssertEqual(try text(at: aside(2)), "{壞")
        let third = book()
        XCTAssertEqual(third.sheet, whole)
        XCTAssertNil(third.cloudSheet)
        // 壞的那份沒了（使用者換了手機、自己清掉）：恢復傳
        try FileManager.default.removeItem(at: aside(2))
        XCTAssertEqual(book().cloudSheet, whole)
    }

    func test合回來時這段時間蓋的與點的都留著() throws {
        try write("{壞", to: fileURL)
        let first = book()
        _ = try first.start(house, at: 0, state: rich, now: now).get()
        teach(first)
        // 另存的那份其實是好的（那時候手機還鎖著）
        try write(good, to: copyURL)
        let again = book()
        XCTAssertEqual(again.plots.keys.sorted(), [0, 3])
        XCTAssertEqual(again.tree.nodes.keys.sorted(), ["learn:1:t2", "tech:0:t2"])
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(again.cloudSheet, again.sheet)
        XCTAssertEqual(book().sheet, again.sheet)
    }

    func test沒地方另存就不蓋掉原檔另存的最多九份() throws {
        // 連壞十二次：前九次各留一份，之後的不寫、原檔留在原地
        for round in 1 ... 12 {
            try write("{壞 \(round)", to: fileURL)
            let stuck = book()
            stuck.start(house, at: 0, state: rich, now: now)
            XCTAssertEqual(stuck.plots[0]?.paid, 100)
            XCTAssertEqual(stuck.isSaved, round <= 9)
            XCTAssertNil(stuck.cloudSheet)
        }
        XCTAssertEqual(try names().count, 10)
        for slot in 1 ... 9 {
            XCTAssertEqual(try text(at: aside(slot)), "{壞 \(slot)")
        }
        XCTAssertEqual(try text(at: fileURL), "{壞 12")
    }

    func test旁邊有另存的就不從第一版升級() throws {
        let old = #"{"builtAt":{"t2":[1000,2000]},"seenCards":["chatter"]}"#
        try write(old, to: folder.appendingPathComponent(TribeBook.oldFileName))
        try write("{壞", to: copyURL)
        let loaded = book()
        XCTAssertTrue(loaded.plots.isEmpty)
        XCTAssertFalse(loaded.hasSeenCard(.chatter))
        XCTAssertNil(loaded.cloudSheet)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func test清除連另存的一起刪之後照常傳() throws {
        try write("{壞", to: fileURL)
        try write("{壞 舊的", to: copyURL)
        let first = book()
        XCTAssertNil(first.cloudSheet)
        first.reset()
        XCTAssertTrue(first.isSaved)
        XCTAssertEqual(try names(), [TribeBook.fileName])
        XCTAssertEqual(first.cloudSheet, TribeSheet())
        _ = try first.start(house, at: 0, state: rich, now: now).get()
        XCTAssertEqual(book().cloudSheet, first.sheet)
    }
}
