@testable import Douzhang
import XCTest

/// 樹頁上按了之後：釘、不釘、讓村民挑，換一格只重畫那兩格，「下一樣」與說明卡寫什麼。
@MainActor
final class GroveDeskTests: XCTestCase {
    private let now = Moment.local(2026, 11, 18, 12)
    private let axe = GroveItem(god: .forge, tier: 1)
    private let tag = GroveTag(name: "工作", goods: .stone)

    /// 工作 30 分：有一點石頭，什麼都還蓋不起
    private func makeBench() -> TreeBench {
        var record = Store.blank()
        record.days[Sample.key(3)] = November.day(
            SackSample.quiet(November.bean(3, 8, 0, len: 30, typeId: "t2"))
        )
        let book = TribeBook(folder: nil, defaults: nil)
        let bench = TreeBench(desk: TribeDesk(), state: record, book: book, trips: nil)
        bench.refresh(now: now)
        return bench
    }

    private func shot(_ bench: TreeBench) throws -> TribeSnapshot {
        try XCTUnwrap(bench.desk.snapshot)
    }

    func test釘了馬上重算而且講一句() throws {
        let bench = makeBench()
        bench.pin(axe.text, now: now)
        let next = try shot(bench).grove.next
        XCTAssertEqual(next.item, axe)
        XCTAssertEqual(next.how, .own)
        let name = WordsTribe.thingName(.forge, tier: 1)
        XCTAssertEqual(bench.desk.toast?.text, "釘住\(name)，下一趟先帶它缺的")
        // 釘不會打開後面部落的半頁
        XCTAssertNil(bench.desk.picked)
    }

    func test不釘與讓村民挑() throws {
        let bench = makeBench()
        let auto = try GroveNextLook.make(shot(bench), tag: tag)
        XCTAssertEqual(auto.title, "村民挑的下一樣")
        XCTAssertEqual(auto.move?.label, "不釘")
        bench.pin(try XCTUnwrap(auto.move).pin, now: now)
        let off = try GroveNextLook.make(shot(bench), tag: tag)
        XCTAssertEqual(off.title, "沒有釘。物資照標籤帶：工作帶石頭。")
        XCTAssertNil(off.thing)
        XCTAssertNil(bench.desk.toast)
        bench.pin(try XCTUnwrap(off.move).pin, now: now + 1)
        XCTAssertEqual(try shot(bench).grove.next.how, .auto)
    }

    func test換一格只有兩格變了() throws {
        let made = try shot(makeBench())
        let field = GroveItem(god: .earth, tier: 1)
        let before = GroveLook.rows(made, picked: field).flatMap(\.cells)
        let after = GroveLook.rows(made, picked: axe).flatMap(\.cells)
        XCTAssertEqual(before.count, 30)
        XCTAssertEqual(zip(before, after).filter { $0 != $1 }.count, 2)
    }

    func test說明卡還不夠的可以釘釘了變灰() throws {
        let bench = makeBench()
        let cell = try XCTUnwrap(shot(bench).grove.cell(axe))
        let card = try GroveCardLook.make(cell, in: shot(bench))
        XCTAssertEqual(card.ask, .pin)
        XCTAssertEqual(card.needs.map(\.goods), [.stone, .wood])
        bench.pin(axe.text, now: now)
        XCTAssertEqual(try GroveCardLook.make(cell, in: shot(bench)).ask, .pinned)
    }
}
