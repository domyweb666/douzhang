@testable import Douzhang
import XCTest

/// 科技樹的字（WordsTree、WordsTreeNodes）：93 顆的名字、每種畫面的那一句、入口的膠囊、換物資。
/// 份數從外面帶進來，這裡只查句子怎麼組。樹頁的字在 WordsGroveTests。
final class TreeWordsTests: XCTestCase {
    private let banned = ["番茄", "村子", "解鎖", "開啟", "旅程", "擁抱", "踏上", "賦能", "釋放", " 0 份"]

    private var houses: [String] {
        TribeGod.allCases.flatMap { WordsTribe.buildings($0) }
    }

    private var sides: [String] {
        TribeGod.allCases.flatMap { WordsTreeNodes.techs($0) + WordsTreeNodes.rites($0) }
    }

    private var joins: [String] {
        TreeJoinKind.allCases.map { WordsTreeNodes.joinName($0) }
    }

    func test九十三顆都有名字而且不重複() {
        let names = houses + sides + joins
        XCTAssertEqual(houses.count, 30)
        XCTAssertEqual(sides.count, 60)
        XCTAssertEqual(joins.count, 3)
        XCTAssertFalse(names.contains { $0.isEmpty })
        XCTAssertEqual(Set(names).count, 93)
    }

    func test名字不跟小東西撞() {
        let smalls = Set(TribeGod.allCases.map { WordsTribe.smallName($0) })
        XCTAssertTrue(smalls.isDisjoint(with: sides + joins))
    }

    func test每條線每一欄都是五顆而且照排拿得到() {
        for god in TribeGod.allCases {
            XCTAssertEqual(WordsTreeNodes.techs(god).count, TribeRule.tiers)
            XCTAssertEqual(WordsTreeNodes.rites(god).count, TribeRule.tiers)
        }
        XCTAssertEqual(WordsTreeNodes.name(.tech, god: .earth, row: 1), "引水")
        XCTAssertEqual(WordsTreeNodes.name(.rite, god: .earth, row: 1), "祈雨")
        XCTAssertEqual(WordsTreeNodes.name(.learn, god: .earth, row: 1), "水井")
        XCTAssertEqual(WordsTreeNodes.name(.tech, god: .earth, row: 9), "")
        // 自訂標籤是無名之神那一條線
        let custom = TreeNode(typeId: "t1797000000000", branch: .learn, row: 1)
        XCTAssertEqual(WordsTreeNodes.name(custom), "長屋")
    }

    func test房子開出什麼() {
        XCTAssertEqual(WordsTreeNodes.opened(.earth, row: 1), ["引水", "祈雨", "倉庫的蓋法"])
        // 最後一棟後面沒有下一棟
        XCTAssertEqual(WordsTreeNodes.opened(.earth, row: 4), ["以物易物", "趕集"])
    }

    func test每種畫面都有一句而且沒有不准用的詞() {
        var lines = TreeShow.allCases.map { WordsTreeNodes.show($0, god: .stars) }
        lines += houses + sides + joins
        lines += [
            WordsTree.pillSpoken(ready: 2),
            WordsTree.swapNote(rate: 2, lot: 10), WordsTree.swapFull(2000),
        ]
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            for word in banned {
                XCTAssertFalse(line.contains(word), "\(line) 裡有 \(word)")
            }
        }
    }

    func test首頁膠囊有蓋得起的才帶幾樣() {
        XCTAssertEqual(WordsTree.pill(ready: 0), "科技樹")
        XCTAssertEqual(WordsTree.pill(ready: 2), "科技樹 2")
        XCTAssertEqual(WordsTree.pillSpoken(ready: 0), "科技樹")
        XCTAssertEqual(WordsTree.pillSpoken(ready: 2), "科技樹，蓋得起 2 樣")
    }

    func test換物資的字() {
        XCTAssertEqual(WordsTree.swapNote(rate: 2, lot: 10), "2 份換 1 份，最少換 10 份。先選要給的，再選要拿的。")
        XCTAssertEqual(WordsTree.swapGiveNote(amount: 20), "滿 20 份可以換")
        XCTAssertEqual(
            WordsTree.swapTakeNote(gave: 20, from: .grain, got: 10),
            "用 20 份穀子換 10 份"
        )
        XCTAssertEqual(WordsTree.swapCount(gave: 100, got: 50), "給 100 份，拿到 50 份")
        XCTAssertEqual(WordsTree.swapGive(.grain), "給穀子")
        XCTAssertEqual(WordsTree.swapTake(.stone), "拿石頭")
        XCTAssertEqual(
            WordsTree.swapped(gave: 20, from: .grain, got: 10, into: .stone),
            "20 份穀子換成 10 份石頭"
        )
    }
}
