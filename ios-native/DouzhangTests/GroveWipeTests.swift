@testable import Douzhang
import XCTest

/// 清除所有資料：先刪旁邊的舊檔、最後才存空的；沒刪掉的要說、下次打開再刪、不會合回來。
@MainActor
final class GroveWipeTests: XCTestCase {
    private let suite = "GroveWipeTests-" + UUID().uuidString

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var copyURL: URL {
        folder.appendingPathComponent(TribeFile.copyName(1))
    }

    override func tearDownWithError() throws {
        let files = FileManager.default
        if files.fileExists(atPath: folder.path) {
            // 測試把資料夾鎖起來過：先解開才刪得掉
            let inside = folder.appendingPathComponent(TribeFile.copyName(1))
            for url in [folder, inside] where files.fileExists(atPath: url.path) {
                try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
            }
            try files.removeItem(at: folder)
        }
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: UserDefaults(suiteName: suite))
    }

    private func write(_ text: String, to name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: folder.appendingPathComponent(name))
    }

    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    private func lock(_ url: URL, _ isLocked: Bool) throws {
        let mode = isLocked ? 0o500 : 0o700
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }

    /// 存空檔那一刻旁邊已經沒有舊資料：哪一步被關掉，都不會是「看起來清完了、舊檔還在」。
    func test存空檔之前舊資料都刪了() throws {
        try write(GroveSaves.mid, to: TribeFile.name)
        let first = book()
        first.markCardSeen(.chatter)
        try write(GroveSaves.join, to: TribeFile.copyName(1))
        try write("{壞", to: TribeFile.copyName(4))
        try write(#"{"builtAt":{"t2":[1000]}}"#, to: TribeFile.oldName)
        var seen: [[String]] = []
        first.onChange = { [self] in
            seen.append((try? names()) ?? [])
        }
        XCTAssertTrue(first.reset())
        XCTAssertEqual(seen, [[TribeFile.name]])
        XCTAssertEqual(first.cloudSheet, TribeSheet())
        XCTAssertTrue(book().sheet.isEmpty)
    }

    /// 刪到一半被關掉：旁邊的沒了、現在的檔還在。部落照樣看得到，再清一次就乾淨。
    func test中途被關掉的可以再清一次() throws {
        try write(GroveSaves.mid, to: TribeFile.name)
        XCTAssertTrue(TribeFile(folder: folder).wipe())
        let again = book()
        XCTAssertFalse(again.plots.isEmpty)
        XCTAssertTrue(again.reset())
        XCTAssertEqual(try names(), [TribeFile.name])
        XCTAssertTrue(book().sheet.isEmpty)
    }

    func test刪不掉的要說沒清乾淨下次打開再刪() throws {
        try write("{}", to: TribeFile.name)
        // 旁邊那一份是個鎖住的資料夾：裡面的東西刪不掉
        try FileManager.default.createDirectory(at: copyURL, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: copyURL.appendingPathComponent("x"))
        try lock(copyURL, true)
        let first = book()
        first.adopt(GroveSample.sheet())
        XCTAssertFalse(first.reset())
        XCTAssertTrue(first.isSaved)
        XCTAssertTrue(first.sheet.isEmpty)
        // 剩下的那一份不擋同步
        XCTAssertEqual(first.cloudSheet, TribeSheet())
        // 還是刪不掉：之後蓋的都在
        first.adopt(GroveSample.sheet())
        XCTAssertEqual(book().sheet, GroveSample.sheet())
        XCTAssertEqual(try names().count, 2)
        try lock(copyURL, false)
        XCTAssertEqual(book().sheet, GroveSample.sheet())
        XCTAssertEqual(try names(), [TribeFile.name])
        XCTAssertNil(UserDefaults(suiteName: suite)?.object(forKey: TribeFile.leftKey))
    }

    func test清過沒刪掉的那一份不會合回來() throws {
        let first = book()
        first.markCardSeen(.chatter)
        try write(GroveSaves.join, to: TribeFile.copyName(1))
        try lock(folder, true)
        XCTAssertFalse(first.reset())
        XCTAssertFalse(first.isSaved)
        XCTAssertNil(first.cloudSheet)
        XCTAssertTrue(book().plots.isEmpty)
        try lock(folder, false)
        XCTAssertTrue(book().plots.isEmpty)
        XCTAssertEqual(try names(), [TribeFile.name])
    }
}
