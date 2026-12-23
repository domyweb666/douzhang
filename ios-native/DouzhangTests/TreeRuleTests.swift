@testable import Douzhang
import XCTest

/// 樹上每一格現在怎樣，對原型（logic.js）跑出來的答案（TreeAnswers，由 gen_answers.mjs 產生）。
/// 這裡紅了先看規則是不是真的要改；要改就改 logic.js 再跑一次工具，不准改答案檔。
final class TreeRuleTests: XCTestCase {
    private let ids = TreeSample.presets + [TreeSample.custom]

    private func letter(_ state: TreeState) -> String {
        switch state {
        case .locked: "l"
        case .open: "o"
        case .learned: "k"
        case .site: "s"
        case .built: "b"
        case .done: "d"
        }
    }

    /// 主幹、技術、祭典各五個字，跟答案檔同一個寫法。
    private func cells(_ line: TreeLine) -> String {
        [line.trunk, line.tech, line.rite]
            .map { column in column.map { letter($0.state) }.joined() }
            .joined(separator: " ")
    }

    // MARK: 7.1-1 對原型

    func test六位神三欄五排的狀態跟原型一樣() throws {
        for answer in TreeAnswer.all {
            let tree = answer.yard.shot.tree
            XCTAssertEqual(tree.lines.map(\.id), ids, answer.name)
            for line in tree.lines {
                let want = try XCTUnwrap(answer.lines[line.id], answer.name)
                XCTAssertEqual(cells(line), want.cells, "\(answer.name) \(line.id)")
                XCTAssertEqual(line.trunk.map(\.node.row), [0, 1, 2, 3, 4])
                XCTAssertEqual(line.rite.map(\.node), TreeRule.rows.map {
                    TreeSample.node(line.id, .rite, $0)
                })
            }
        }
    }

    func test每一格的價錢折扣餘額點亮幾顆跟原型一樣() throws {
        for answer in TreeAnswer.all {
            let yard = answer.yard
            let effects = TreeEffects(yard.tree)
            for line in yard.shot.tree.lines {
                let want = try XCTUnwrap(answer.lines[line.id], answer.name)
                let note = "\(answer.name) \(line.id)"
                XCTAssertEqual(line.trunk.map(\.cost), want.learn, note)
                XCTAssertEqual(line.tech.map(\.cost), TreeAnswerTable.tech, note)
                XCTAssertEqual(line.rite.map(\.cost), TreeAnswerTable.rite, note)
                XCTAssertEqual(line.buildCosts, want.build, note)
                XCTAssertEqual(effects.small(line.id), want.small, note)
                XCTAssertEqual(effects.cut(line.id), want.cut, note)
                XCTAssertEqual(line.stock.balance, want.balance, note)
                XCTAssertEqual(line.lit, want.lit, note)
            }
        }
    }

    func test下一棟與要先學的那一顆跟原型一樣() throws {
        for answer in TreeAnswer.all {
            let offers = answer.yard.shot.offers
            for (typeId, want) in answer.lines {
                let note = "\(answer.name) \(typeId)"
                let house = offers.first { $0.typeId == typeId && $0.tier > 0 }
                XCTAssertEqual(house?.tier ?? 0, want.next, note)
                XCTAssertEqual(house?.gate != nil, want.isGated, note)
                let small = try XCTUnwrap(offers.first { $0.typeId == typeId && $0.tier == 0 })
                XCTAssertEqual(small.cost, want.small, note)
                XCTAssertNil(small.gate, note)
                guard let house else { continue }
                // 空地清單上的價錢就是樹上那一棟現在的價錢；要先學的那一列不能動工
                XCTAssertEqual(house.cost, want.build[house.tier - 1], note)
                XCTAssertEqual(house.balance, want.balance, note)
                if want.isGated {
                    XCTAssertEqual(house.gate, TreeSample.node(typeId, .learn, house.tier - 1))
                    XCTAssertFalse(house.canStart, note)
                }
            }
        }
    }

    func test合的三顆點得起幾顆村民換物資畫面跟原型一樣() {
        for answer in TreeAnswer.all {
            let shot = answer.yard.shot
            let joins = shot.tree.joins
            XCTAssertEqual(joins.map(\.kind), TreeJoinKind.allCases, answer.name)
            XCTAssertEqual(joins.map { letter($0.state) }.joined(), answer.joins, answer.name)
            XCTAssertEqual(shot.tree.ready, answer.ready, answer.name)
            XCTAssertEqual(shot.folk, answer.folk, answer.name)
            XCTAssertEqual(shot.tree.swapRate ?? 0, answer.swapRate, answer.name)
            XCTAssertEqual(shot.tree.shows.keys.map(\.rawValue).sorted(), answer.shows, answer.name)
            // 分頁上有沒有小圓點：這一頁有點得起的
            for line in shot.tree.lines {
                XCTAssertEqual(line.isHot, line.hotCells > 0, answer.name)
            }
        }
    }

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

/// 樹上一格另外帶的：還差幾份、是不是更後面的（圖換成問號）、工地蓋到幾成。
final class TreeCellTests: XCTestCase {
    func test還差幾份照餘額算點過的蓋好的是零() throws {
        var yard = TreeYardSample(["t2": 200])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.balance("t2"), 100)
        XCTAssertEqual(yard.cell("t2", .learn, 1)?.need, 0)
        XCTAssertEqual(yard.cell("t2", .tech, 0)?.need, 0)
        // 還沒開的也寫還差幾份：400 份的那一顆差 300
        XCTAssertEqual(yard.cell("t2", .tech, 4)?.need, 300)
        XCTAssertEqual(yard.cell("t2", .learn, 4)?.need, 50)
        _ = try yard.light("t2", .tech, 0).get()
        XCTAssertEqual(yard.cell("t2", .tech, 0)?.need, 0)
        XCTAssertEqual(yard.cell("t2", .learn, 0)?.need, 0)
        // 付了 40 剩 60：90 份的祭典差 30
        XCTAssertEqual(yard.cell("t2", .rite, 1)?.need, 30)
    }

    func test更後面的才換成問號下一步就輪到的照畫() throws {
        var yard = TreeYardSample(["t2": 200])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        // 主幹：第 2 棟可以學；第 3 棟還不能、但下一步就輪到；第 4 棟更後面
        XCTAssertEqual(yard.cell("t2", .learn, 1)?.state, .open)
        XCTAssertEqual(yard.cell("t2", .learn, 2)?.isFar, false)
        XCTAssertEqual(yard.cell("t2", .learn, 3)?.isFar, true)
        // 分支：同一排的房子還不會蓋，就是更後面
        XCTAssertEqual(yard.cell("t2", .tech, 1)?.isFar, true)
        XCTAssertEqual(yard.cell("t2", .rite, 0)?.isFar, false)
        _ = try yard.light("t2", .learn, 1).get()
        XCTAssertEqual(yard.cell("t2", .learn, 1)?.state, .learned)
        XCTAssertEqual(yard.cell("t2", .tech, 1)?.state, .locked)
        XCTAssertEqual(yard.cell("t2", .tech, 1)?.isFar, false)
        // 開了的、點過的都不是
        XCTAssertEqual(yard.cell("t2", .tech, 0)?.isFar, false)
    }

    func test工地蓋到幾成只有在蓋的那一格有() throws {
        var yard = TreeYardSample(["t2": 240])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.light("t2", .learn, 1).get()
        // 剩 90 份全送進第二棟（300 份）
        _ = try yard.start("t2", tier: 2, at: 1).get()
        let site = try XCTUnwrap(yard.cell("t2", .learn, 1))
        XCTAssertEqual(site.state, .site)
        XCTAssertEqual(try XCTUnwrap(site.share), 0.3, accuracy: 0.0001)
        XCTAssertNil(yard.cell("t2", .learn, 0)?.share)
        XCTAssertNil(yard.cell("t2", .learn, 2)?.share)
        XCTAssertNil(yard.cell("t2", .tech, 1)?.share)
    }
}
