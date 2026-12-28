@testable import Douzhang
import XCTest

/// app 的殼接上部落的小本子：匯出、匯入、自動備份帶著擺法。真的 AppModel、真的存檔。
/// 番茄那一半的備份測試在 BackupFilesTests、AppModelCloudTests，答案不變。
@MainActor
final class AppModelTribeTests: XCTestCase {
    private let now = TribeSample.now
    private let rich = TribeSample.have(["t2": 120, "t4": 40])
    private let house = TribeSample.offer("t2", tier: 1)

    private var small: TribePlot {
        TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: now, doneAt: now)
    }

    /// 開一個手機裡有 r1 的殼，接上一本只放記憶體的小本子。
    private func open(_ stage: CloudStage) async throws -> (shell: AppShell, book: TribeBook) {
        let shell = try await AppShell.open(stage, CloudStage.holding("r1"))
        let book = TribeBook(folder: nil, defaults: nil)
        shell.model.attach(book)
        return (shell, book)
    }

    /// 一個要匯入的檔：裡面是 r9；plots 不給就沒有部落那一欄。
    private func importFile(_ stage: CloudStage, plots: [Int: TribePlot] = [:]) throws -> URL {
        let plain = try StateEncoding.text(CloudStage.holding("r9"))
        let text = BackupTribe.spliced(plain, plots: plots)
        let url = stage.root.appendingPathComponent("incoming.json")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func exported(_ model: AppModel) throws -> String {
        model.exportBackup()
        let url = try XCTUnwrap(model.exportFile?.url)
        let text = try String(contentsOf: url, encoding: .utf8)
        model.exportFinished()
        return text
    }

    private func autoBackup(_ shell: AppShell) throws -> URL {
        let names = try FileManager.default.contentsOfDirectory(atPath: shell.backups.path)
        return try shell.backups.appendingPathComponent(XCTUnwrap(names.first))
    }

    // MARK: 匯出

    func test匯出檔帶擺法地上空的不帶() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        let plain = try exported(shell.model)
        XCTAssertNil(BackupTribe.plots(in: plain))
        XCTAssertFalse(plain.contains(#""tribe""#))
        book.start(house, at: 3, state: rich, now: now)
        let text = try exported(shell.model)
        XCTAssertEqual(BackupTribe.plots(in: text), book.plots)
        let state = try StateDecoding.parseBackup(text)
        XCTAssertEqual(SyncSample.beans(state).map(\.id), ["r1"])
    }

    /// 畫面傳進來的時刻帶小數，備份檔裡是整毫秒：不能因此整欄不帶
    func test真的動工的時刻帶小數匯出照樣有部落() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        _ = try book.start(house, at: 3, state: rich, now: now + 0.25).get()
        XCTAssertEqual(book.plots[3]?.startedAt, now + 0.25)
        let plain = try StateEncoding.text(CloudStage.holding("r1"))
        let found = try XCTUnwrap(BackupTribe.sheet(in: shell.model.withBooks(plain)))
        XCTAssertEqual(found.plots.keys.sorted(), [3])
        XCTAssertEqual(found.plots[3]?.startedAt, now)
        XCTAssertEqual(found.plots[3]?.doneAt, now)
        XCTAssertNotNil(try BackupTribe.sheet(in: exported(shell.model)))
    }

    func test沒接小本子匯出照舊() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let shell = try await AppShell.open(stage, CloudStage.holding("r1"))
        defer { shell.close() }
        XCTAssertNil(shell.model.tribe)
        let text = try exported(shell.model)
        XCTAssertFalse(text.contains(#""tribe""#))
        let state = try StateDecoding.parseBackup(text)
        XCTAssertEqual(SyncSample.beans(state).map(\.id), ["r1"])
    }

    // MARK: 匯入

    func test匯入有擺法的檔取消不換() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        book.start(house, at: 3, state: rich, now: now)
        let before = book.sheet
        try shell.model.importPicked(.success(importFile(stage, plots: [7: small])))
        XCTAssertNotNil(shell.model.pendingImport)
        XCTAssertEqual(book.held, TribeSheet(plots: [7: small]))
        // 還沒按之前什麼都沒換
        XCTAssertEqual(book.sheet, before)
        shell.model.cancelImport()
        XCTAssertEqual(book.sheet, before)
        XCTAssertEqual(shell.ids, ["r1"])
        // 下一次選的檔沒帶擺法：上一次拿著的不留
        try shell.model.importPicked(.success(importFile(stage)))
        XCTAssertNil(book.held)
    }

    func test匯入有擺法的檔按了換掉才換() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        book.start(house, at: 3, state: rich, now: now)
        try shell.model.importPicked(.success(importFile(stage, plots: [7: small])))
        let incoming = try XCTUnwrap(shell.model.pendingImport)
        // 確認框收掉時系統會先叫到取消，才輪到「換掉」那顆鈕
        shell.model.cancelImport()
        shell.model.confirmImport(incoming)
        XCTAssertEqual(shell.ids, ["r9"])
        XCTAssertEqual(book.plots, [7: small])
        XCTAssertEqual(book.marks.keys.sorted(), [3, 7])
        XCTAssertNil(book.held)
    }

    func test匯入沒有擺法的檔擺法留著() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        book.start(house, at: 3, state: rich, now: now)
        let before = book.sheet
        try shell.model.importPicked(.success(importFile(stage)))
        let incoming = try XCTUnwrap(shell.model.pendingImport)
        XCTAssertNil(book.held)
        shell.model.confirmImport(incoming)
        XCTAssertEqual(shell.ids, ["r9"])
        XCTAssertEqual(book.sheet, before)
    }

    // MARK: 自動備份

    func test匯入前的自動備份有原本的擺法而且還能匯入() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        book.start(house, at: 3, state: rich, now: now)
        let original = book.plots
        try shell.model.importPicked(.success(importFile(stage, plots: [7: small])))
        let incoming = try XCTUnwrap(shell.model.pendingImport)
        shell.model.confirmImport(incoming)
        let backup = try autoBackup(shell)
        XCTAssertEqual(BackupFiles.readTribe(backup)?.plots, original)
        let state = try BackupFiles.readImport(backup).get()
        XCTAssertEqual(SyncSample.beans(state).map(\.id), ["r1"])
        // 後悔了：把那份自動備份匯回來，番茄與擺法都回來
        shell.model.importPicked(.success(backup))
        try shell.model.confirmImport(XCTUnwrap(shell.model.pendingImport))
        XCTAssertEqual(shell.ids, ["r1"])
        XCTAssertEqual(book.plots, original)
    }

    func test本機檔讀不懂時自動備份與匯出都是原文() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let home = stage.root.appendingPathComponent(AppShell.name)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let url = home.appendingPathComponent(StateFile.fileName)
        try "{讀不懂".write(to: url, atomically: true, encoding: .utf8)
        let shell = try await AppShell.open(stage)
        defer { shell.close() }
        let book = TribeBook(folder: nil, defaults: nil)
        shell.model.attach(book)
        book.start(house, at: 3, state: rich, now: now)
        XCTAssertTrue(shell.model.unreadable)
        XCTAssertTrue(shell.model.backUpSaved())
        let backup = try autoBackup(shell)
        XCTAssertEqual(try String(contentsOf: backup, encoding: .utf8), "{讀不懂")
        XCTAssertEqual(try exported(shell.model), "{讀不懂")
    }
}
