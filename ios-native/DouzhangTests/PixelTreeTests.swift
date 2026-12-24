@testable import Douzhang
import XCTest

/// 科技樹換成像素介面之後的純算（介面改版 DD5）：連線怎麼切、「合」兩邊是哪兩棟、
/// 說明卡有多少要多少拆成幾項、分頁上的數字點陣字形畫不畫得出來。
/// 局面是手排的（TreeDeskTests.swift 的 TreeDeskSample）。
@MainActor
final class PixelTreeTests: XCTestCase {
    // MARK: 連線怎麼切

    func test實線一段到底() {
        XCTAssertEqual(TreeRopes.bits(length: 12, isSolid: true), [0 ... 12])
        XCTAssertEqual(TreeRopes.bits(length: 40, isSolid: true, fromEnd: true), [0 ... 40])
    }

    func test虛線畫兩格空一格從頭排起() {
        // 12 點是四格：畫兩格、空一格、剩一格畫短的
        XCTAssertEqual(TreeRopes.bits(length: 12, isSolid: false), [0 ... 6, 9 ... 12])
        XCTAssertEqual(TreeRopes.bits(length: 48, isSolid: false).count, 6)
    }

    func test往下那一條從尾巴排起整段的貼著下一棟() {
        XCTAssertEqual(
            TreeRopes.bits(length: 15, isSolid: false, fromEnd: true),
            [9 ... 15, 0 ... 6]
        )
        // 長度不是整數格：切短的那一段在上面（牌子那一頭）
        XCTAssertEqual(
            TreeRopes.bits(length: 13, isSolid: false, fromEnd: true),
            [7 ... 13, 0 ... 4]
        )
    }

    func test不到一格不畫() {
        XCTAssertEqual(TreeRopes.bits(length: 0, isSolid: true), [])
        XCTAssertEqual(TreeRopes.bits(length: 2.9, isSolid: false), [])
        XCTAssertEqual(TreeRopes.bits(length: 3, isSolid: false), [0 ... 3])
    }

    func test合的連線照中間那顆的狀態() {
        XCTAssertEqual(TreeRopes.join(TreeDeskSample.plow(.locked, need: [:])), .far)
        XCTAssertEqual(TreeRopes.join(TreeDeskSample.plow(.open, need: [:])), .near)
        XCTAssertEqual(TreeRopes.join(TreeDeskSample.plow(.done, need: [:])), .lit)
    }

    // MARK: 「合」兩邊是哪兩棟

    func test兩邊各是那條線的第二棟蓋好沒看現在的狀態() {
        let forge = TreeDeskSample.line("t2", [.built, .built, .locked, .locked, .locked])
        let made = TreeDeskSample.shot([TreeDeskSample.earth, forge])
        let sides = PixelTreeJoin.sides(TreeDeskSample.plow(.locked, need: [:]), in: made)
        XCTAssertEqual(sides.map(\.name), ["水井", "窯"])
        XCTAssertEqual(sides.map(\.isBuilt), [false, true])
        XCTAssertEqual(sides.first?.house, TreeHouse(god: .earth, tier: 2, color: .red))
        XCTAssertEqual(sides.last?.house.god, .forge)
    }

    func test那個標籤被刪了當成還沒蓋() {
        let made = TreeDeskSample.shot([TreeDeskSample.earth])
        let sides = PixelTreeJoin.sides(TreeDeskSample.plow(.locked, need: [:]), in: made)
        XCTAssertEqual(sides.count, 2)
        XCTAssertEqual(sides.last?.name, "窯")
        XCTAssertEqual(sides.last?.isBuilt, false)
    }

    func test自訂標籤有好幾個用規則挑中的那一個() {
        let first = TreeDeskSample.line("c1", [.built, .open, .locked, .locked, .locked])
        let second = TreeDeskSample.line("c2", [.built, .built, .locked, .locked, .locked])
        let made = TreeDeskSample.shot([first, second])
        let feast = TreeJoinCell(
            kind: .feast,
            state: .locked,
            parts: ["c2": 100],
            need: [:],
            waits: [TreeNode(typeId: "t5", branch: .learn, row: 1)]
        )
        let sides = PixelTreeJoin.sides(feast, in: made)
        XCTAssertEqual(sides.map(\.name), ["馬廄", "長屋"])
        XCTAssertEqual(sides.map(\.isBuilt), [false, true])
        // 規則沒挑（一個都還沒蓋好）就拿第一個自訂標籤
        let none = TreeJoinCell(kind: .feast, state: .locked, parts: [:], need: [:], waits: [])
        XCTAssertEqual(PixelTreeJoin.sides(none, in: made).last?.isBuilt, false)
    }

    // MARK: 說明卡、分頁、字

    func test有多少要多少一種物資一項() {
        let earth = TreeDeskSample.earth
        let forge = TreeDeskSample.line("t2", [.built, .built, .locked, .locked, .locked])
        let open = TreeDeskSample.plow(.open, need: [:])
        let made = TreeDeskSample.shot([earth, forge], joins: [open])
        let well = TreeCardText.make(made, picked: .node(earth.trunk[1].node))
        XCTAssertEqual(well.owned, [TreeCardOwned(color: .red, text: "穀子 120／50")])
        let field = TreeCardText.make(made, picked: .node(earth.trunk[0].node))
        XCTAssertEqual(field.owned, [])
        let plow = TreeCardText.make(made, picked: .join(.plow))
        XCTAssertEqual(plow.owned.map(\.text), ["穀子 120／100", "石頭 120／100"])
        XCTAssertEqual(plow.have, "穀子 120／100　石頭 120／100")
    }

    func test分頁上的數字點陣字形都畫得出來() {
        // 點陣字形只有半形斜線：給全形的那一格會不見
        let count = WordsTree.count(lit: 2, of: 15)
        XCTAssertEqual(count, "2/15")
        XCTAssertTrue(count.allSatisfy { PixelDigitArt.glyphs[$0] != nil })
    }

    func test合兩邊的小字() {
        XCTAssertEqual(WordsPixelTree.sideState(isBuilt: false), "還沒蓋")
        XCTAssertEqual(WordsPixelTree.sideState(isBuilt: true), "蓋好了")
        XCTAssertEqual(WordsPixelTree.back, "部落")
    }

    // MARK: 版面的數字對在像素格上

    func test方塊含線是單數格正中間接得到連線() {
        let unit = Tokens.Pixel.unit
        let cells = Tokens.PixelTree.tileOuter / unit
        XCTAssertEqual(cells, cells.rounded())
        XCTAssertEqual(Int(cells) % 2, 1)
        XCTAssertEqual(Tokens.PixelTree.ropeDrop, unit * CGFloat(Int(cells) / 2))
        XCTAssertEqual(Tokens.PixelTree.rope.truncatingRemainder(dividingBy: unit), 0)
        XCTAssertEqual(Tokens.PixelTree.joinRope.truncatingRemainder(dividingBy: unit), 0)
        // 兩邊那兩棟比中間那顆小，往下移整數格才對得到同一條線
        XCTAssertEqual(Tokens.PixelTree.sideDrop, unit)
    }
}
