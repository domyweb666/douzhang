@testable import Douzhang
import XCTest

/// 殼接上匯出表格與行事曆：沒買不給、暫存檔用完刪掉、收下才寫、合進來的不寫。
@MainActor
final class AppModelTableTests: XCTestCase {
    private let suite = "AppModelTableTests"

    /// 正在計時、已經響了的一趟；行事曆是假的、開著、買了。
    private func ringing(
        _ stage: CloudStage,
        _ door: FakeCalendar
    ) async throws -> (model: AppModel, running: Task<Void, Never>) {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let home = stage.root.appendingPathComponent("table")
        let file = StateFile(folder: home)
        let start = TimeText.nowMillis() - 26 * Moment.minute
        var state = Store.blank()
        state.doing = "寫第三章"
        XCTAssertTrue(file.save(Machine.start(state, now: start)))
        let model = try AppModel(
            file: file,
            backups: BackupFiles(folder: home),
            cloud: stage.phone("table").link,
            calendar: CalendarLink(door: door, defaults: defaults)
        )
        let running = Task { await model.run() }
        await CloudStage.until("讀完檔") { model.loaded }
        model.setFull(.owned)
        await model.calendar.turn(true)
        return (model, running)
    }

    func test收下寫一筆合進來的不寫() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let door = FakeCalendar()
        let (model, running) = try await ringing(stage, door)
        defer { running.cancel() }
        model.keep(text: "")
        await model.calendar.sending?.value
        model.takeCloud(CloudStage.holding("r9"))
        model.keep(text: "")
        await model.calendar.sending?.value
        let titles = await door.titles
        XCTAssertEqual(titles, ["寫第三章"])
        model.flushSaves()
    }

    func test作廢不寫() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let door = FakeCalendar()
        let (model, running) = try await ringing(stage, door)
        defer { running.cancel() }
        model.voidBean(reason: "其他", text: "")
        XCTAssertNil(model.calendar.sending)
        model.flushSaves()
    }

    func test沒買不匯買了寫出暫存檔分享完刪掉() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let shell = try await AppShell.open(stage, CloudStage.holding("r1"))
        defer { shell.close() }
        let model = shell.model
        model.page = .pack
        for status in [FullStatus.unknown, .notOwned] {
            model.setFull(status)
            model.exportTable()
            XCTAssertFalse(model.makingTable)
        }
        model.setFull(.owned)
        model.exportTable()
        await CloudStage.until("表格好了") { model.exportFile != nil }
        let url = try XCTUnwrap(model.exportFile?.url)
        XCTAssertEqual(url.pathExtension, "csv")
        let data = try Data(contentsOf: url)
        XCTAssertEqual(data, Data(TableRule.text(model.state).utf8))
        model.exportFinished()
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func test整理完人已經離開設定就不開分享() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let shell = try await AppShell.open(stage, CloudStage.holding("r1"))
        defer { shell.close() }
        let model = shell.model
        model.setFull(.owned)
        model.page = .pack
        model.exportTable()
        model.page = .home
        await CloudStage.until("整理完") { !model.makingTable }
        await CloudStage.moment()
        XCTAssertNil(model.exportFile)
    }
}
