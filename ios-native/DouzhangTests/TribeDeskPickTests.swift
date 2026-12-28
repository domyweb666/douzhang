@testable import Douzhang
import XCTest

/// 樹頁與首頁共用的兩個入口：去選地（pick）、開樹頁（openTree）。
@MainActor
final class TribeDeskPickTests: XCTestCase {
    private let axe = GroveItem(god: .forge, tier: 1)

    private func desk(full: Bool = false) -> TribeDesk {
        let made = TribeDesk()
        let book = TribeBook(folder: nil, defaults: nil)
        if full {
            let small = TribeSample.plot("t2", tier: 0)
            let all = (0 ..< TribeRule.plotCount).map { ($0, small) }
            book.adopt(TribeSheet(plots: Dictionary(uniqueKeysWithValues: all)))
        }
        made.refresh(TribeSample.have(["t2": 120]), book: book, now: TribeSample.now)
        return made
    }

    func test選了要蓋的樹頁先收再開樹頁選地就收() {
        let desk = desk()
        desk.openTree(at: axe)
        XCTAssertTrue(desk.tree.isOpen)
        XCTAssertEqual(desk.treeItem, axe)
        desk.pick(axe)
        XCTAssertFalse(desk.tree.isOpen)
        XCTAssertEqual(desk.planting, axe)
        desk.openTree()
        XCTAssertFalse(desk.placing)
        XCTAssertNil(desk.treeItem)
    }

    func test點首頁下一樣蓋得起去選地其他開樹頁() {
        let desk = desk()
        XCTAssertFalse(desk.follow(.short(axe, [GroveShare(goods: .wood, amount: 40)])))
        XCTAssertTrue(desk.tree.isOpen)
        XCTAssertEqual(desk.treeItem, axe)
        XCTAssertFalse(desk.follow(.pick))
        XCTAssertNil(desk.treeItem)
        // 畫面拿著舊的、其實還蓋不起：照樣只開樹頁
        XCTAssertFalse(desk.follow(.ready(axe)))
        XCTAssertNil(desk.planting)
    }

    func test地滿了只講一句不進選地() {
        let desk = desk(full: true)
        desk.pick(axe)
        XCTAssertFalse(desk.placing)
        XCTAssertEqual(desk.toast?.text, "地滿了，先拆一樣小東西")
    }
}
