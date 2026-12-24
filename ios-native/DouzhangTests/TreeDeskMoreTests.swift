@testable import Douzhang
import XCTest

/// 說明卡與節點的字、連線、版面怎麼從算好的那一份（TreeShot）變出來。
/// 局面是手排的（TreeDeskTests.swift 的 TreeDeskSample），只查畫面這一層。
@MainActor
final class TreeDeskMoreTests: XCTestCase {
    // MARK: 說明卡與節點的字

    func test說明卡寫什麼() {
        let earth = TreeDeskSample.earth
        let made = TreeDeskSample.shot([earth])
        XCTAssertEqual(TreeCardText.make(made, picked: nil), .empty)
        let gone = TreeKey.node(TreeNode(typeId: "t9", branch: .tech, row: 0))
        XCTAssertEqual(TreeCardText.make(made, picked: gone), .empty)
        let well = TreeCardText.make(made, picked: .node(earth.trunk[1].node))
        XCTAssertEqual(well.title, "水井")
        XCTAssertEqual(well.kind, "房子")
        XCTAssertEqual(well.line, "蓋好之後開出：引水、祈雨、倉庫的蓋法。蓋要 300 份穀子。")
        XCTAssertEqual(well.have, "穀子 120／50")
        XCTAssertEqual(well.ask, TreeAsk.learn(50))
        let field = TreeCardText.make(made, picked: .node(earth.trunk[0].node))
        XCTAssertEqual(field.line, "它開出了：輪耕、播種祭、水井的蓋法。")
        XCTAssertNil(field.have)
    }

    func test點亮之後那句話() {
        let earth = TreeDeskSample.earth
        let made = TreeDeskSample.shot([earth])
        let god = WordsTribe.godName(.earth)
        XCTAssertEqual(
            TreeCardText.litLine(made, key: .node(earth.trunk[1].node)),
            "學會蓋水井了，回部落選地"
        )
        XCTAssertEqual(
            TreeCardText.litLine(made, key: .node(earth.tech[0].node)),
            "學會輪耕：\(god)的房子便宜一成"
        )
        XCTAssertTrue(TreeCardText.litLine(made, key: .join(.almanac)).hasPrefix("學會曆書："))
    }

    func test節點畫成什麼樣() {
        let row = TreeDeskSample.earth
        let key = TreeKey.node(row.trunk[1].node)
        let open = TreeGrid.look(row.trunk[1], in: row, picked: key)
        XCTAssertEqual(open.name, "水井")
        XCTAssertEqual(open.under, "50 份")
        XCTAssertTrue(open.canPay)
        XCTAssertTrue(open.isPicked)
        XCTAssertEqual(open.house, TreeHouse(god: .earth, tier: 2, color: .red))
        XCTAssertEqual(open.spoken, "水井，房子，可以學，50 份，穀子有 120")
        let tech = TreeGrid.look(row.tech[1], in: row, picked: key)
        XCTAssertNil(tech.house)
        XCTAssertFalse(tech.canPay)
        XCTAssertEqual(tech.spoken, "引水，技術，還沒輪到，120 份")
        let site = TreeDeskSample.cell("t1", .learn, 1, .site)
        XCTAssertEqual(TreeGrid.under(site, state: .site), "蓋到 40%")
    }

    // MARK: 版面

    func test一排多高與卡片多高() {
        // 一排最矮：方塊（含線）加下面多出來的牌子
        let least = Tokens.PixelTree.tileOuter + 30
        XCTAssertEqual(TreeGrid.rowHeight(room: 600, rows: 5, labels: 30), 120)
        XCTAssertEqual(TreeGrid.rowHeight(room: 100, rows: 5, labels: 30), least)
        XCTAssertEqual(TreeCard.height(fitted: 10, most: 400), Tokens.TreePage.cardMin)
        XCTAssertEqual(TreeCard.height(fitted: 900, most: 400), 400)
    }

    func test連線蓋好的那一排是金色虛線點亮的是實線() {
        let row = TreeDeskSample.earth
        let rows = row.trunk.indices
        let lefts = rows.compactMap { TreeRopes.side(row.tech, row: $0, in: row) }
        let rights = rows.compactMap { TreeRopes.side(row.rite, row: $0, in: row) }
        let sides = lefts + rights
        let downs = rows.compactMap { TreeRopes.down(row, row: $0) }
        // 每排左右各一條，五排中間往下四條
        XCTAssertEqual(sides.count, 10)
        XCTAssertEqual(downs.count, 4)
        XCTAssertEqual((sides + downs).filter { $0 == .near }.count, 3)
        XCTAssertEqual((sides + downs).filter { $0 == .lit }.count, 0)
        XCTAssertEqual(downs.first, .near)
        let grown = TreeDeskSample.line("t1", [.built, .learned, .locked, .locked, .locked])
        XCTAssertEqual(TreeRopes.down(grown, row: 0), .lit)
        XCTAssertNil(TreeRopes.down(grown, row: 4))
        XCTAssertNil(TreeRopes.side([], row: 0, in: row))
        // 排得很擠：牌子下面沒有空（不到一格），往下那一條不畫
        XCTAssertEqual(TreeRopes.bits(length: 2, isSolid: false, fromEnd: true), [])
    }
}
