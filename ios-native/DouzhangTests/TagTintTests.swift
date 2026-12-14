@testable import Douzhang
import XCTest

/// 12-13 多米選的「同色分深淺」：同一色的標籤照設定裡的順序，第 1 個原色、第 2 個淺一階、第 3 個深一階，
/// 第 4 個起輪回。只在畫面上算，存檔的顏色不改。12-15 番茄改五色，新安裝的五個標籤各一色。
final class TagTintTests: XCTestCase {
    private func tag(_ id: String, _ color: TomatoColor) -> TagType {
        TagType(id: id, name: id, len: 25, color: color)
    }

    func test新安裝五個標籤各一色都是原色() {
        let state = Store.blank()
        let types = state.settings.types
        XCTAssertEqual(types.map(\.color), [.red, .pink, .green, .yellow, .orange])
        XCTAssertEqual(Set(types.map(\.color.tone)).count, TomatoTone.allCases.count)
        XCTAssertEqual(state.tint(of: types[0]), TagTint(color: .red, step: 0))
        for type in types {
            XCTAssertEqual(state.tint(of: type).step, 0, type.name)
        }
    }

    func test舊資料紫和粉算同一色藍和綠算同一色紅和橘分開() {
        let list = [
            tag("a", .purple), tag("b", .pink), tag("c", .blue),
            tag("d", .green), tag("e", .red), tag("f", .orange),
        ]
        let steps = ["a", "b", "c", "d", "e", "f"].map { TagTint.step(of: $0, in: list) }
        XCTAssertEqual(steps, [0, 1, 0, 1, 0, 0])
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

    /// 運動改成跟一般同色（紅），畫面上淺一階，存的還是 red
    private func sportRed() -> AppState {
        var state = Store.blank()
        state.settings.types[4].color = .red
        return state
    }

    func test存檔的顏色不改() throws {
        let state = sportRed()
        XCTAssertEqual(state.tint(typeId: "t5").step, 1)
        let read = try StateDecoding.parse(StateEncoding.text(state))
        XCTAssertEqual(read.settings.types.map(\.color), [.red, .pink, .green, .yellow, .red])
    }

    func test動態島用標籤自己的顯示色() {
        var state = sportRed()
        state.settings.typeId = "t5"
        let card = LivePlan.card(state, now: Moment.local(2026, 12, 13, 9))
        let shown = TagTint(color: .red, step: 1)
        XCTAssertEqual(card.tint, LivePlan.hex(Tokens.Tomato.body(shown, dark: false)))
        XCTAssertNotEqual(card.tint, LivePlan.hex(Tokens.Tomato.body(.red, dark: false)))
    }
}
