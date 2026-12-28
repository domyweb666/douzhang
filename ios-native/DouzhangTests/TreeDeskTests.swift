@testable import Douzhang
import XCTest

/// 樹頁共用的那一份（TreeDesk）與說明卡那顆鈕怎麼從算好的那一份（TreeShot）變出來。
/// 規則算得對不對是 TreeRuleTests 的事；這裡的局面是手排的（TreeDeskSample），只查畫面這一層。
/// 說明卡與節點的字、連線、版面在 TreeDeskMoreTests。
@MainActor
final class TreeDeskTests: XCTestCase {
    // MARK: 開、換頁、收

    func test第一次開停在選著的標籤之後停在上次那一頁() {
        let desk = TreeDeskSample.makeDesk()
        desk.open(at: nil)
        desk.settle(first: "t2")
        XCTAssertTrue(desk.isOpen)
        XCTAssertEqual(desk.page, "t2")
        desk.turn(to: nil)
        desk.closeAll()
        desk.open(at: nil)
        desk.settle(first: "t2")
        // 上次看的是「合」，不會被拉回選著的標籤
        XCTAssertNil(desk.page)
    }

    func test帶著一顆開就停在那一頁選著它() {
        let desk = TreeDeskSample.makeDesk()
        let key = TreeKey.node(TreeNode(typeId: "t1", branch: .tech, row: 0))
        desk.planting = TreeNode(typeId: "t2", branch: .learn, row: 0)
        desk.open(at: key)
        desk.settle(first: "t2")
        XCTAssertEqual(desk.page, "t1")
        XCTAssertEqual(desk.picked, key)
        XCTAssertNil(desk.planting)
        desk.open(at: .join(.plow))
        XCTAssertNil(desk.page)
        XCTAssertEqual(desk.picked, TreeKey.join(.plow))
    }

    func test換頁放掉選著的那顆標籤被刪了回第一頁() {
        let desk = TreeDeskSample.makeDesk()
        desk.open(at: .node(TreeNode(typeId: "t2", branch: .learn, row: 0)))
        desk.turn(to: "t2")
        XCTAssertNotNil(desk.picked)
        desk.turn(to: "t1")
        XCTAssertNil(desk.picked)
        desk.turn(to: "t2")
        desk.refresh(TreeDeskSample.shot([TreeDeskSample.earth]))
        desk.settle(first: "t2")
        XCTAssertEqual(desk.page, "t1")
    }

    func test去選地樹頁收掉全部收掉時選地也收() {
        let desk = TreeDeskSample.makeDesk()
        let well = TreeNode(typeId: "t1", branch: .learn, row: 1)
        desk.open(at: .node(well))
        desk.plant(well)
        XCTAssertFalse(desk.isOpen)
        XCTAssertEqual(desk.planting, well)
        desk.moving = 3
        desk.closeAll()
        XCTAssertNil(desk.planting)
        XCTAssertNil(desk.moving)
        XCTAssertNil(desk.picked)
        // 上次看的那一頁留著
        XCTAssertEqual(desk.page, "t1")
    }

    // MARK: 說明卡那顆鈕

    func test鈕照狀態是哪一種() {
        let row = TreeDeskSample.earth
        XCTAssertEqual(TreeAsk.make(row.trunk[0], in: row), .built)
        XCTAssertEqual(TreeAsk.make(row.trunk[1], in: row), .learn(50))
        XCTAssertEqual(TreeAsk.make(row.tech[0], in: row), .light(120))
        let dear = TreeDeskSample.cell("t1", .rite, 0, .open, cost: 90, need: 30)
        XCTAssertEqual(TreeAsk.make(dear, in: row), .short(30))
        let done = TreeDeskSample.cell("t1", .tech, 0, .done)
        XCTAssertEqual(TreeAsk.make(done, in: row), .learned)
        // 還沒輪到：房子等上一棟，技術等同一排的房子
        let well = TreeNode(typeId: "t1", branch: .learn, row: 1)
        XCTAssertEqual(TreeAsk.make(row.trunk[2], in: row), .wait([well]))
        XCTAssertEqual(TreeAsk.make(row.tech[1], in: row), .wait([well]))
        // 點亮拿掉了：舊樹頁那兩種鈕按不動
        XCTAssertFalse(TreeAsk.learn(50).isActive)
        XCTAssertFalse(TreeAsk.light(40).isActive)
        XCTAssertFalse(TreeAsk.short(30).isActive)
    }

    func test會蓋了看這條線有沒有工地() {
        let free = TreeDeskSample.line("t1", [.built, .learned, .locked, .locked, .locked])
        XCTAssertEqual(TreeAsk.make(free.trunk[1], in: free), .plant)
        let busy = TreeDeskSample.line("t1", [.built, .site, .learned, .locked, .locked])
        XCTAssertEqual(TreeAsk.make(busy.trunk[1], in: busy), .send)
        XCTAssertEqual(TreeAsk.make(busy.trunk[2], in: busy), .busy)
        // 第一棟開局就會蓋：給成「可以學、0 份」也當會蓋了
        let first = TreeDeskSample.cell("t1", .learn, 0, .open, cost: 0)
        XCTAssertEqual(TreeAsk.state(first), .learned)
    }

    func test合的鈕與兩種物資的字() {
        let lines = [
            TreeDeskSample.earth,
            TreeDeskSample.line("t2", [.built, .built, .locked, .locked, .locked], balance: 70),
        ]
        let short = TreeDeskSample.plow(.open, need: ["t1": 0, "t2": 30])
        let made = TreeDeskSample.shot(lines, joins: [short])
        XCTAssertEqual(TreeAsk.make(short), .short(30))
        let ready = TreeDeskSample.plow(.open, need: ["t1": 0, "t2": 0])
        XCTAssertEqual(TreeAsk.make(ready), .light(200))
        XCTAssertEqual(TreeAsk.make(TreeDeskSample.plow(.locked, need: [:])), .wait(short.waits))
        XCTAssertEqual(TreeAsk.make(TreeDeskSample.plow(.done, need: [:])), .learned)
        XCTAssertFalse(TreeFind.canPay(short))
        XCTAssertEqual(TreeFind.payers(made, short), ["t1", "t2"])
        let text = TreeCardText.make(made, picked: .join(.plow))
        XCTAssertEqual(text.title, "犁")
        XCTAssertEqual(text.have, "穀子 120／100　石頭 70／100")
        XCTAssertEqual(TreeJoinGrid.look(short, in: made, picked: nil).under, "穀子 100＋石頭 100")
    }
}

/// 樹頁測試手排的局面，TreeDeskTests 與 TreeDeskMoreTests 共用。
@MainActor
enum TreeDeskSample {
    private static let costs = [100, 300, 600, 900, 1200]

    static func stock(_ typeId: String, balance: Int) -> TribeStock {
        let god = TribeRule.god(typeId)
        return TribeStock(
            id: typeId,
            god: god,
            goods: TribeRule.goods(god),
            tagName: typeId == "t1" ? "一般" : "工作",
            color: .red,
            earned: balance,
            spent: 0,
            balance: balance
        )
    }

    /// 規則那邊的型別只在這三個地方建：欄位有變，改這裡就好。
    static func cell(
        _ typeId: String,
        _ branch: TreeBranch,
        _ row: Int,
        _ state: TreeState,
        cost: Int = 50,
        need: Int = 0
    ) -> TreeCell {
        TreeCell(
            node: TreeNode(typeId: typeId, branch: branch, row: row),
            state: state,
            cost: cost,
            need: need,
            isFar: false,
            share: state == .site ? 0.4 : nil,
            perk: branch == .tech ? .cut(10) : nil,
            show: branch == .rite ? .rain : nil
        )
    }

    /// 一條線：trunk 給五棟的狀態，技術與祭典跟著同一排的房子（蓋好了才開）。
    static func line(_ typeId: String, _ trunk: [TreeState], balance: Int = 120) -> TreeLine {
        func side(_ branch: TreeBranch) -> [TreeCell] {
            trunk.indices.map { row in
                cell(typeId, branch, row, trunk[row] == .built ? .open : .locked, cost: 120)
            }
        }
        return TreeLine(
            stock: stock(typeId, balance: balance),
            trunk: trunk.indices.map { cell(typeId, .learn, $0, trunk[$0]) },
            tech: side(.tech),
            rite: side(.rite),
            lit: trunk.filter { $0 == .built }.count,
            isHot: true,
            buildCosts: costs
        )
    }

    static func shot(_ lines: [TreeLine], joins: [TreeJoinCell] = []) -> TreeShot {
        TreeShot(lines: lines, joins: joins, ready: 0, swapRate: nil, shows: [:])
    }

    static func plow(_ state: TreeState, need: [String: Int]) -> TreeJoinCell {
        TreeJoinCell(
            kind: .plow,
            state: state,
            parts: ["t1": 100, "t2": 100],
            need: need,
            waits: [
                TreeNode(typeId: "t1", branch: .learn, row: 1),
                TreeNode(typeId: "t2", branch: .learn, row: 1),
            ]
        )
    }

    static var earth: TreeLine {
        line("t1", [.built, .open, .locked, .locked, .locked])
    }

    static func makeDesk() -> TreeDesk {
        let desk = TreeDesk()
        desk.refresh(shot([earth, line("t2", [.learned, .locked, .locked, .locked, .locked])]))
        return desk
    }
}
