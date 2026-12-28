@testable import Douzhang
import XCTest

/// 錶在背景叫醒 app：存檔還沒讀完就到的要排著等，不能當成空的、也不能丟掉。
@MainActor
final class AppModelWristTests: XCTestCase {
    /// 還沒開始讀檔的一份 app，存檔先擺好。
    private func sleeping(_ stage: CloudStage, _ state: AppState) throws -> AppModel {
        let home = stage.root.appendingPathComponent("wrist")
        let file = StateFile(folder: home)
        XCTAssertTrue(file.save(state))
        let model = try AppModel(
            file: file,
            backups: BackupFiles(folder: home.appendingPathComponent("backups")),
            cloud: stage.phone("wrist").link
        )
        model.fullStatus = .owned
        return model
    }

    private func wish(_ move: WristWish.Move, _ id: String, seeing state: AppState) -> WristWish {
        let now = TimeText.nowMillis()
        return WristWish(
            id: id,
            move: move,
            pressedAt: now,
            seen: WristPlan.mark(state, now: now),
            tagId: state.settings.typeId
        )
    }

    func test冷啟動時兩下一起到只開一趟() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let blank = Store.blank()
        let model = try sleeping(stage, blank)
        let first = wish(.start, "a", seeing: blank)
        let second = wish(.start, "b", seeing: blank)
        async let one = model.hear(first)
        async let two = model.hear(second)
        let answers = await [one, two]
        XCTAssertEqual(answers.filter { $0.refusal == nil }.count, 1)
        XCTAssertEqual(answers.filter { $0.refusal == .changed }.count, 1)
        XCTAssertEqual(answers.compactMap(\.note).map(\.card.stage), [.focus, .focus])
        XCTAssertEqual(model.phase, .focus)
    }

    func test冷啟動收下的是存檔裡那一趟而且存進檔裡() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let long = TimeText.nowMillis() - 26 * Moment.minute
        var rang = Machine.start(Store.blank(), now: long)
        rang = Machine.setDraft(rang, text: "寫到一半")
        let model = try sleeping(stage, rang)
        let keep = wish(.keep, "a", seeing: rang)
        let answer = await model.hear(keep)
        XCTAssertNil(answer.refusal)
        XCTAssertEqual(answer.note?.card.stage, .rest)
        let again = await model.hear(keep)
        XCTAssertNil(again.refusal, "重送的當成做過了")
        let saved = model.file.load().state
        let beans = saved.days.values.flatMap(\.beans)
        XCTAssertEqual(beans.count, 1)
        XCTAssertEqual(beans.first?.clue, "寫到一半")
    }

    func test沒買只回鎖著的那一份狀態不動() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let blank = Store.blank()
        let model = try sleeping(stage, blank)
        model.fullStatus = .notOwned
        let answer = await model.hear(wish(.start, "a", seeing: blank))
        XCTAssertEqual(answer.refusal, .noFull)
        XCTAssertEqual(answer.note?.card, .locked)
        XCTAssertNil(model.state.current)
    }
}
