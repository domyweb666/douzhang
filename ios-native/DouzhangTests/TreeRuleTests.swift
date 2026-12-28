@testable import Douzhang
import XCTest

/// 以前那棵樹的表與鍵：舊檔裡點過的節點還要認得，開過的畫面、多給的物資才留得住。
/// 價錢、點亮、折扣的規則 2026-12-29 換成一棵樹了（GroveRuleTests、GroveAnswerTests）。
final class TreeRuleTests: XCTestCase {
    private let ids = TreeSample.presets + [TreeSample.custom]

    // MARK: 表

    func test每條線每一排的技術與祭典跟原型一樣() {
        XCTAssertEqual(Set(TreeAnswerTable.perks.keys), Set(ids))
        for typeId in ids {
            let god = TribeRule.god(typeId)
            let perks = TreeRule.rows.map { row in
                TreeTable.perk(god, row: row).map { String(describing: $0) } ?? ""
            }
            XCTAssertEqual(perks, TreeAnswerTable.perks[typeId], typeId)
            let shows = TreeRule.rows.map { TreeTable.show(god, row: $0)?.rawValue ?? "" }
            XCTAssertEqual(shows, TreeAnswerTable.shows[typeId], typeId)
            // 學蓋法那一欄不給東西、不開畫面
            XCTAssertNil(TreeTable.perk(TreeSample.node(typeId, .learn, 1)))
            XCTAssertNil(TreeTable.show(TreeSample.node(typeId, .tech, 1)))
        }
        XCTAssertNil(TreeTable.perk(.earth, row: 5))
        XCTAssertNil(TreeTable.show(.earth, row: -1))
        XCTAssertEqual(Array(TreeRule.rows), [0, 1, 2, 3, 4])
    }

    func test合的三顆要哪兩條線給什麼跟原型一樣() {
        XCTAssertEqual(TreeJoinKind.allCases.map(\.rawValue), ["plow", "almanac", "feast"])
        for kind in TreeJoinKind.allCases {
            let name = kind.rawValue
            // 無名之神沒有預設標籤：答案檔裡是那個自訂標籤
            let sides = TreeTable.gods(kind).map { TreeTable.presetId($0) ?? TreeSample.custom }
            XCTAssertEqual(sides, TreeAnswerTable.joinSides[name], name)
            let perks = TreeTable.perks(kind).map { String(describing: $0) }
            XCTAssertEqual(perks, TreeAnswerTable.joinPerks[name], name)
            XCTAssertEqual(TreeTable.show(kind)?.rawValue ?? "", TreeAnswerTable.joinShows[name])
        }
        XCTAssertEqual(TreeRule.joinRow, TreeAnswerTable.joinRow)
        XCTAssertEqual(TreeRule.joinCost, TreeAnswerTable.joinCost)
    }

    /// 存檔裡的名字定了就不能改：改了別人手機上點過的節點就不認得了。
    func test寫進存檔的名字沒變() {
        XCTAssertEqual(TreeBranch.allCases.map(\.rawValue), ["learn", "tech", "rite"])
        XCTAssertEqual(TreeSample.key("t2", .learn, 1).text, "learn:1:t2")
        XCTAssertEqual(TreeSample.key("t1", .tech, 0).text, "tech:0:t1")
        XCTAssertEqual(TreeKey.join(.plow).text, "join:plow")
        XCTAssertEqual(TreeShow.allCases.count, 22)
    }

    func test節點的鍵拆得開而且寫回去一字不差才收() {
        let good = ["learn:1:t2", "tech:0:t1", "rite:4:t1797000000000", "rite:4:a:b", "join:feast"]
        for text in good {
            XCTAssertEqual(TreeKey(text)?.text, text)
        }
        // 標籤編號放最後：裡面有冒號也拆得開
        XCTAssertEqual(TreeKey("rite:4:a:b"), TreeSample.key("a:b", .rite, 4))
        let long = String(repeating: "x", count: Params.cloudTribeIdChars + 1)
        let bad = [
            "", "learn", "learn:1", "learn:01:t1", "learn:+1:t1", "learn:5:t1", "learn:-1:t1",
            "spell:1:t1", "tech:0:", "join:", "join:rain", "join:plow:t1", "tech:0:" + long,
        ]
        for text in bad {
            XCTAssertNil(TreeKey(text), text)
        }
    }
}
