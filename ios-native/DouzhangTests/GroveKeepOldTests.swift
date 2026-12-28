@testable import Douzhang
import XCTest

/// 升版前的原檔抄一份、清除、裝回舊版、匯入（LL 規格 2.3，2.4 第 6 條）。
@MainActor
final class GroveKeepOldTests: XCTestCase {
    private let suite = "GroveKeepOldTests-" + UUID().uuidString
    private let now = GroveSample.now
    private let state = TreeSample.state(["t1": 900, "t2": 900, "t3": 900], customs: ["t6"])

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    private var backupURL: URL {
        folder.appendingPathComponent(TribeFile.backupName)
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

    private func text(at url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    private func version(at url: URL) throws -> Int? {
        try JSONRead.int(BackupTribe.parsed(text(at: url))?["v"])
    }

    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    // MARK: 原檔抄一份

    func test打開就抄一個字都不改之後不蓋() throws {
        try write(GroveSaves.all87, to: fileURL)
        let first = book()
        // 抄好了才傳得出去（傳出去的就是第 4 版）；現在的檔還沒動
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(try text(at: backupURL), GroveSaves.all87)
        XCTAssertEqual(try text(at: fileURL), GroveSaves.all87)
        XCTAssertNotNil(first.cloudSheet)
        first.markCardSeen(.chatter)
        XCTAssertTrue(first.isSaved)
        XCTAssertEqual(try text(at: backupURL), GroveSaves.all87)
        XCTAssertEqual(try GroveSample.phone(text(at: backupURL)), first.sheet)
        book().markCardSeen(.knocker)
        XCTAssertEqual(try text(at: backupURL), GroveSaves.all87)
        // 裝回舊版又蓋了新的、再更新：最早那一份還在
        try write(GroveSaves.mid, to: fileURL)
        let again = book()
        again.markCardSeen(.chatter)
        XCTAssertEqual(try version(at: fileURL), 4)
        XCTAssertEqual(try text(at: backupURL), GroveSaves.all87)
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
    }

    func test抄不成就不寫不傳下次再試() throws {
        try write(GroveSaves.mid, to: fileURL)
        // 那個位置被一個有東西的資料夾佔住：抄不進去，可是主檔寫得動
        try FileManager.default.createDirectory(at: backupURL, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: backupURL.appendingPathComponent("x"))
        let stuck = book()
        // 什麼都還沒動也不傳：雲端那份會先變成第 4 版
        XCTAssertNil(stuck.cloudSheet)
        for kind in [TribeSpiritKind.chatter, .knocker] {
            stuck.markCardSeen(kind)
            XCTAssertFalse(stuck.isSaved)
            XCTAssertNil(stuck.cloudSheet)
            XCTAssertEqual(try text(at: fileURL), GroveSaves.mid)
            // 這次的留在記憶體
            XCTAssertTrue(stuck.hasSeenCard(kind))
        }
        try FileManager.default.removeItem(at: backupURL)
        stuck.markOracleSeen("2026-11-09")
        XCTAssertTrue(stuck.isSaved)
        XCTAssertEqual(stuck.cloudSheet, stuck.sheet)
        XCTAssertEqual(try text(at: backupURL), GroveSaves.mid)
        XCTAssertTrue(book().hasSeenCard(.chatter))
    }

    func test全新安裝與第一版升級的沒有第三版可以抄() throws {
        book().markCardSeen(.chatter)
        XCTAssertEqual(try names(), [TribeBook.fileName])
        try FileManager.default.removeItem(at: folder)
        try write(
            #"{"builtAt":{"t2":[1000]}}"#,
            to: folder.appendingPathComponent(TribeBook.oldFileName)
        )
        XCTAssertEqual(book().plots.count, 1)
        XCTAssertEqual(try names(), [TribeBook.oldFileName, TribeBook.fileName].sorted())
    }

    /// 更新那一刻手機還鎖著：第 3 版的原檔先被搬到旁邊，之後合回來時留著當那一份，不刪。
    func test另存的第三版合回來之後留著當原檔() throws {
        try write(GroveSaves.join, to: folder.appendingPathComponent(TribeFile.copyName(1)))
        let loaded = book()
        XCTAssertEqual(loaded.sheet, GroveSample.phone(GroveSaves.join))
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(try text(at: backupURL), GroveSaves.join)
        XCTAssertNotNil(loaded.cloudSheet)
        // 之後再有另存的：已經抄過，合完就刪
        try write(GroveSaves.mid, to: folder.appendingPathComponent(TribeFile.copyName(1)))
        _ = book()
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(try text(at: backupURL), GroveSaves.join)
    }

    func test清除連抄的那一份一起刪也不會又抄一次() throws {
        // 還沒寫過第 4 版就清除：原檔不能先被抄起來
        try write(GroveSaves.mid, to: fileURL)
        book().reset()
        XCTAssertEqual(try names(), [TribeBook.fileName])
        XCTAssertTrue(book().sheet.isEmpty)
        // 寫過之後、旁邊還有一份第 3 版的
        try write(GroveSaves.mid, to: fileURL)
        let second = book()
        second.markCardSeen(.chatter)
        XCTAssertEqual(try names().count, 2)
        second.adopt(GroveSample.sheet())
        try write(GroveSaves.join, to: folder.appendingPathComponent(TribeFile.copyName(3)))
        second.reset()
        XCTAssertEqual(try names(), [TribeBook.fileName])
        XCTAssertTrue(second.loads.isEmpty)
        XCTAssertNil(second.pinned)
        XCTAssertTrue(book().sheet.isEmpty)
    }

    // MARK: 裝回舊版、匯入、新手

    /// 舊版讀不懂 4：原檔搬到旁邊、寫自己的第 3 版。再更新，兩份合起來。
    func test裝回舊版再更新第四版的合回來() throws {
        try write(GroveSaves.mid, to: fileURL)
        let first = book()
        var next = first.sheet
        next.plots[30] = GroveSample.plot("earth:4")
        next.marks[30] = now
        next.carry = GroveSample.sheet().carry
        next.pin = GroveSample.sheet().pin
        first.adopt(next)
        let aside = folder.appendingPathComponent(TribeFile.copyName(1))
        try FileManager.default.moveItem(at: fileURL, to: aside)
        let small = #"{"typeId":"t3","tier":0,"paid":50,"startedAt":2000,"doneAt":2000}"#
        try write(#"{"v":3,"plots":{"20":\#(small)},"marks":{"20":2000}}"#, to: fileURL)
        let again = book()
        XCTAssertEqual(again.plots.count, first.plots.count + 1)
        XCTAssertEqual(again.plots[30], first.plots[30])
        XCTAssertEqual(again.loads, first.loads)
        XCTAssertEqual(again.pinned, first.pinned)
        XCTAssertEqual(try names(), [TribeBook.fileName, TribeFile.backupName].sorted())
        XCTAssertEqual(try text(at: backupURL), GroveSaves.mid)
        XCTAssertEqual(book().sheet, again.sheet)
    }

    func test匯入第三版與第四版的備份() throws {
        let plain = #"{"days":{},"lastLine":-1}"#
        let mine = book()
        mine.adopt(GroveSample.sheet())
        // 第 3 版：地塊換掉，樹合起來，每一趟先裝什麼與釘的留著
        mine.hold(BackupTribe.sheet(in: #"{"days":{},"tribe":\#(GroveSaves.mid)}"#))
        mine.adoptHeld(now: now + 100)
        let old = try XCTUnwrap(GroveSample.phone(GroveSaves.mid))
        XCTAssertEqual(mine.plots, old.plots)
        XCTAssertEqual(mine.loads, GroveSample.sheet().carry)
        XCTAssertEqual(mine.pinned, GroveSample.sheet().pin)
        // 第 4 版：先裝什麼取聯集、釘的後改的贏
        var theirs = GroveSample.sheet()
        theirs.carry = ["r5": [GroveSample.load(.hide, 4)]]
        theirs.pin = GrovePin(item: "", time: now + 50)
        mine.hold(BackupTribe.sheet(in: BackupTribe.spliced(plain, sheet: theirs)))
        mine.adoptHeld(now: now + 200)
        XCTAssertEqual(mine.plots, theirs.plots)
        XCTAssertEqual(mine.loads.count, 3)
        XCTAssertEqual(mine.pinned, theirs.pin)
        XCTAssertEqual(book().sheet, mine.sheet)
    }

    /// 第一趟收下就記 carry：要傳，但還是新手。
    func test記了一趟先裝什麼還是新手但是要傳() {
        let fresh = book()
        fresh.adopt(TribeSheet(carry: ["r1": [GroveSample.load(.wood, 9)]]))
        XCTAssertEqual(fresh.cloudSheet?.isEmpty, false)
        XCTAssertTrue(fresh.sheet.isUntouched)
        let stocks = fresh.shot(state, now: now).stocks
        XCTAssertNotNil(TribeGuide.lead(fresh.sheet, stocks: stocks, gain: nil))
        var touched = fresh.sheet
        touched.marks = [3: now]
        XCTAssertFalse(touched.isUntouched)
        XCTAssertNil(TribeGuide.lead(touched, stocks: stocks, gain: nil))
    }
}
