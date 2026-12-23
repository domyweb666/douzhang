@testable import Douzhang
import XCTest

/// 備份檔裡出門紀錄的那一欄：插進原文、從匯入檔讀出來，跟部落那一欄可以同時在。
final class BackupTripsTests: XCTestCase {
    private let base = TripBookSample.now

    /// 五步都走、有順水那一格、出發時有石輪的一趟
    private var far: TripOrder {
        let legs = (1 ... 5).map { [LandSpot(x: 0, y: -$0)] }
        let side = [LandSpot(x: 0, y: -5), LandSpot(x: 1, y: -5)]
        return TripOrder(legs: legs.dropLast() + [side], gift: nil, wheel: true)
    }

    private var sheet: TripSheet {
        TripSheet(
            land: LandSeed(seed: .max, time: base),
            orders: ["r1": TripBookSample.order(1), "r2": far],
            answers: [1: TripAnswer(pick: 1, time: base)],
            mixes: ["jam": base, "kite": base]
        )
    }

    private var plots: [Int: TribePlot] {
        [7: TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: base, doneAt: base)]
    }

    private func stateText(doing: String = "") throws -> String {
        var state = SyncSample.state("2026-11-24", SyncSample.bean("r1", at: base))
        state.doing = doing
        return try StateEncoding.text(state)
    }

    func test沒有紀錄回原文() throws {
        let text = try stateText()
        XCTAssertEqual(BackupTrips.spliced(text, sheet: TripSheet()), text)
        XCTAssertNil(BackupTrips.sheet(in: text))
    }

    func test插完番茄那邊一模一樣紀錄讀得回來() throws {
        for doing in ["", "寫完 } 這一章 {"] {
            let text = try stateText(doing: doing)
            let next = BackupTrips.spliced(text, sheet: sheet)
            XCTAssertTrue(next.hasPrefix(String(text.dropLast())))
            XCTAssertEqual(try StateDecoding.parseBackup(next), try StateDecoding.parseBackup(text))
            XCTAssertEqual(BackupTrips.sheet(in: next), sheet)
            // 插過的不再插第二次
            XCTAssertEqual(BackupTrips.spliced(next, sheet: sheet), next)
        }
    }

    func test跟部落那一欄同時在誰先插都行() throws {
        let text = try stateText()
        let landFirst = BackupTrips.spliced(
            BackupTribe.spliced(text, plots: plots),
            sheet: sheet
        )
        let tripsFirst = BackupTribe.spliced(
            BackupTrips.spliced(text, sheet: sheet),
            plots: plots
        )
        for both in [landFirst, tripsFirst] {
            XCTAssertEqual(BackupTribe.plots(in: both), plots)
            XCTAssertEqual(BackupTrips.sheet(in: both), sheet)
            XCTAssertEqual(try StateDecoding.parseBackup(both), try StateDecoding.parseBackup(text))
        }
    }

    func test怪原文與寫不出去的都回原文() throws {
        let odd = ["{讀不懂", "[1,2]", "{}", "", #"{"v":3,"trips":{}}"#, #"{"v":3,"trips":null}"#]
        for text in odd {
            XCTAssertEqual(BackupTrips.spliced(text, sheet: sheet), text, text)
        }
        var broken = sheet
        broken.mixes["jam"] = .nan
        let text = try stateText()
        XCTAssertEqual(BackupTrips.spliced(text, sheet: broken), text)
    }

    func test那一欄讀不懂版本太新是空的都當沒有() {
        let newer = #"{"v":2,"mixes":{"jam":0}}"#
        let fields = ["7", "null", "[]", "{}", #"{"v":1}"#, newer]
        for field in fields {
            XCTAssertNil(BackupTrips.sheet(in: #"{"v":3,"trips":\#(field)}"#), field)
        }
        XCTAssertNil(BackupTrips.sheet(in: "{壞"))
    }
}

/// 同一欄走真的殼：匯出、匯入前的自動備份、匯入三條路。
@MainActor
final class BackupTripsShellTests: XCTestCase {
    private let mine = TripSheet(orders: ["r1": TripBookSample.order(1)])
    private let theirs = TripSheet(orders: ["r9": TripBookSample.order(2)])

    private func open(_ stage: CloudStage) async throws -> (shell: AppShell, book: TripBook) {
        let shell = try await AppShell.open(stage, CloudStage.holding("r1"))
        let book = TripBook(folder: nil)
        book.take([mine])
        shell.model.attach(book)
        return (shell, book)
    }

    private func importFile(_ stage: CloudStage, _ sheet: TripSheet) throws -> URL {
        let plain = try StateEncoding.text(CloudStage.holding("r9"))
        let url = stage.root.appendingPathComponent("incoming.json")
        let text = BackupTrips.spliced(plain, sheet: sheet)
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func test匯出檔帶出門紀錄() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        shell.model.exportBackup()
        let url = try XCTUnwrap(shell.model.exportFile?.url)
        let text = try String(contentsOf: url, encoding: .utf8)
        shell.model.exportFinished()
        XCTAssertEqual(BackupTrips.sheet(in: text), book.sheet)
    }

    func test匯入合進來自動備份是原本的() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        try shell.model.importPicked(.success(importFile(stage, theirs)))
        let incoming = try XCTUnwrap(shell.model.pendingImport)
        XCTAssertEqual(book.sheet.orders, mine.orders)
        // 確認框收掉時系統會先叫到取消，才輪到「換掉」那顆鈕
        shell.model.cancelImport()
        shell.model.confirmImport(incoming)
        XCTAssertEqual(shell.ids, ["r9"])
        XCTAssertEqual(book.sheet.orders, TripJoin.merged(mine, [theirs]).orders)
        XCTAssertEqual(book.sheet.orders.count, 2)
        let names = try FileManager.default.contentsOfDirectory(atPath: shell.backups.path)
        let backup = try shell.backups.appendingPathComponent(XCTUnwrap(names.first))
        XCTAssertEqual(BackupFiles.readTrips(backup)?.orders, mine.orders)
    }

    func test舊備份沒有這一欄現有的留著上一次拿著的不留() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let (shell, book) = try await open(stage)
        defer { shell.close() }
        try shell.model.importPicked(.success(importFile(stage, theirs)))
        shell.model.cancelImport()
        try shell.model.importPicked(.success(importFile(stage, TripSheet())))
        try shell.model.confirmImport(XCTUnwrap(shell.model.pendingImport))
        XCTAssertEqual(shell.ids, ["r9"])
        XCTAssertEqual(book.sheet.orders, mine.orders)
    }
}
