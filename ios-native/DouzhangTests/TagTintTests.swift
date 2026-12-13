@testable import Douzhang
import XCTest

/// 12-13 多米選的「同色分深淺」：同一色的標籤照設定裡的順序，第 1 個原色、第 2 個淺一階、第 3 個深一階，
/// 第 4 個起輪回。只在畫面上算，存檔的顏色不改。
final class TagTintTests: XCTestCase {
    private func tag(_ id: String, _ color: TomatoColor) -> TagType {
        TagType(id: id, name: id, len: 25, color: color)
    }

    func test新安裝五個標籤一般原色運動淺一階() {
        let state = Store.blank()
        let types = state.settings.types
        XCTAssertEqual(types.map(\.color), [.red, .purple, .blue, .yellow, .red])
        XCTAssertEqual(state.tint(of: types[0]), TagTint(color: .red, step: 0))
        XCTAssertEqual(state.tint(of: types[4]), TagTint(color: .red, step: 1))
        for type in types[1 ... 3] {
            XCTAssertEqual(state.tint(of: type).step, 0, type.name)
        }
    }

    func test舊資料紅和橘算同一色() {
        let list = [tag("a", .red), tag("b", .purple), tag("c", .orange)]
        XCTAssertEqual(TagTint.step(of: "a", in: list), 0)
        XCTAssertEqual(TagTint.step(of: "b", in: list), 0)
        XCTAssertEqual(TagTint.step(of: "c", in: list), 1)
    }

    func test第三個深一階第四個起輪回() {
        let list = [
            tag("a", .purple), tag("b", .pink), tag("x", .blue),
            tag("c", .purple), tag("d", .pink), tag("e", .purple),
        ]
        let steps = ["a", "b", "c", "d", "e"].map { TagTint.step(of: $0, in: list) }
        XCTAssertEqual(steps, [0, 1, 2, 0, 1])
        XCTAssertEqual(TagTint.step(of: "x", in: list), 0)
    }

    func test不在清單裡的算原色() {
        XCTAssertEqual(TagTint.step(of: "nope", in: [tag("a", .red)]), 0)
    }

    func test改順序刪標籤改顏色都跟著重算() {
        var state = Store.blank()
        let sport = state.settings.types[4]
        state.settings.types.swapAt(0, 4)
        XCTAssertEqual(state.tint(of: sport).step, 0)
        state.settings.types.remove(at: 0)
        XCTAssertEqual(state.tint(typeId: "t1").step, 0)
        state.settings.types[0].color = .red
        XCTAssertEqual(state.tint(typeId: "t1").step, 1)
    }

    func test刪掉的標籤排在現有的後面() {
        var state = Store.blank()
        let gone = tag("t9", .purple)
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: 0)]
        XCTAssertEqual(state.tint(typeId: "t9"), TagTint(color: .purple, step: 1))
        XCTAssertEqual(state.tint(typeId: "t2").step, 0)
    }

    func test存檔的顏色不改() throws {
        let state = Store.blank()
        XCTAssertEqual(state.tint(typeId: "t5").step, 1)
        let read = try StateDecoding.parse(StateEncoding.text(state))
        XCTAssertEqual(read.settings.types.map(\.color), Params.presetColors)
    }

    func test動態島用標籤自己的顯示色() {
        var state = Store.blank()
        state.settings.typeId = "t5"
        let card = LivePlan.card(state, now: Moment.local(2026, 12, 13, 9))
        let shown = TagTint(color: .red, step: 1)
        XCTAssertEqual(card.tint, LivePlan.hex(Tokens.Tomato.body(shown, dark: false)))
        XCTAssertNotEqual(card.tint, LivePlan.hex(Tokens.Tomato.body(.red, dark: false)))
    }
}
