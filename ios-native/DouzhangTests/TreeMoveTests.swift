@testable import Douzhang
import XCTest

/// 點亮一顆：能不能點、付多少、「合」的三顆、一條線玩到底（規格 7.1 第 5、9、10 條）。
final class TreeLightTests: XCTestCase {
    func test還沒開的不夠的點過的都點不了() throws {
        var yard = TreeYardSample(["t2": 130])
        XCTAssertEqual(yard.light("t2", .tech, 0), .failure(.notOpen))
        XCTAssertEqual(yard.light("t2", .learn, 1), .failure(.notOpen))
        // 第一棟開局就會，沒有東西可以點
        XCTAssertEqual(yard.light("t2", .learn, 0), .failure(.alreadyDone))
        XCTAssertTrue(yard.tree.isEmpty)
        _ = try yard.start("t2", tier: 1, at: 0).get()
        // 剩 30：40 份的技術差 10
        XCTAssertEqual(yard.light("t2", .tech, 0), .failure(.short(need: 10)))
        let done = try yard.light("t2", .rite, 0).get()
        XCTAssertEqual(done.key, TreeSample.key("t2", .rite, 0))
        XCTAssertEqual(done.paid, ["t2": 30])
        XCTAssertEqual(yard.tree.nodes["rite:0:t2"], TreeBuy(parts: ["t2": 30], time: yard.now))
        XCTAssertEqual(yard.balance("t2"), 0)
        XCTAssertEqual(yard.light("t2", .rite, 0), .failure(.alreadyDone))
        XCTAssertEqual(yard.tree.nodes.count, 1)
        // 不在設定裡的標籤、不認得的排
        XCTAssertEqual(yard.light("gone", .tech, 0), .failure(.notOffered))
        XCTAssertEqual(yard.light("t2", .tech, 7), .failure(.notOffered))
    }

    func test節點記滿了回full() throws {
        var yard = TreeYardSample(["t2": 200])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        for number in 0 ..< TreeRule.nodesMax {
            yard.tree.nodes["later:\(number)"] = TreeBuy(parts: [:], time: yard.now)
        }
        XCTAssertEqual(yard.light("t2", .tech, 0), .failure(.full))
    }

    // MARK: 7.1-5 合

    func test合要兩邊第二棟都蓋好才開() throws {
        var yard = TreeYardSample(["t1": 600, "t2": 600])
        yard.raise("t1", count: 2)
        yard.raise("t2", count: 1)
        let waiting = try XCTUnwrap(yard.join(.plow))
        XCTAssertEqual(waiting.state, .locked)
        XCTAssertEqual(waiting.waits, [TreeSample.node("t2", .learn, 1)])
        XCTAssertEqual(yard.light(.join(.plow)), .failure(.notOpen))
        // 第二棟還在蓋也不算
        yard.plots[5] = TribeSample.plot("t2", tier: 2, paid: 299)
        XCTAssertEqual(yard.join(.plow)?.state, .locked)
        yard.plots[5] = TribeSample.plot("t2", tier: 2)
        let open = try XCTUnwrap(yard.join(.plow))
        XCTAssertEqual(open.state, .open)
        XCTAssertTrue(open.waits.isEmpty)
        XCTAssertEqual(open.parts, ["t1": 100, "t2": 100])
        XCTAssertTrue(open.need.isEmpty)
        XCTAssertTrue(open.isHot)
        // 點亮的條件裡沒有時代、也不看別的「合」
        XCTAssertEqual(yard.join(.almanac)?.state, .locked)
    }

    func test合一邊不夠兩邊都不扣夠了各付一百() throws {
        // 大地剩 200、鍛造剩 60
        var yard = TreeYardSample(["t1": 600, "t2": 460])
        yard.raise("t1", count: 2)
        yard.raise("t2", count: 2)
        XCTAssertEqual(yard.join(.plow)?.need, ["t2": 40])
        XCTAssertEqual(yard.light(.join(.plow)), .failure(.short(need: 40)))
        XCTAssertTrue(yard.tree.isEmpty)
        XCTAssertEqual(yard.balance("t1"), 200)
        XCTAssertEqual(yard.balance("t2"), 60)
        XCTAssertEqual(yard.shot.tree.ready, yard.shot.tree.lines.reduce(0) { $0 + $1.hotCells })
        yard.state = TreeSample.state(["t1": 600, "t2": 500])
        let done = try yard.light(.join(.plow)).get()
        XCTAssertEqual(done.key, .join(.plow))
        XCTAssertEqual(done.paid, ["t1": 100, "t2": 100])
        XCTAssertEqual(yard.balance("t1"), 100)
        XCTAssertEqual(yard.balance("t2"), 0)
        XCTAssertEqual(yard.join(.plow)?.state, .done)
        XCTAssertEqual(yard.light(.join(.plow)), .failure(.alreadyDone))
        // 犁：兩條線的房子再便宜半成
        XCTAssertEqual(yard.shot.tree.lines.first?.buildCosts, TreeAnswerTable.cuts[5])
    }

    func test慶典挑第二棟蓋好餘額最多的自訂標籤一樣多照設定順序() throws {
        let customs = [TreeSample.custom, TreeSample.other]
        var yard = TreeYardSample(["t5": 500, "c1": 500, "c2": 500], customs: customs)
        for typeId in ["t5", "c1", "c2"] {
            yard.raise(typeId, count: 2)
        }
        // 一樣多（各剩 100）：設定裡排前面的那個
        XCTAssertEqual(yard.join(.feast)?.parts, ["t5": 100, "c1": 100])
        yard.state = TreeSample.state(["t5": 500, "c1": 500, "c2": 501], customs: customs)
        XCTAssertEqual(yard.join(.feast)?.parts, ["t5": 100, "c2": 100])
        // 餘額多但第二棟沒蓋好的不挑
        yard.plots = yard.plots.filter { $0.value.typeId != "c2" || $0.value.tier == 1 }
        XCTAssertEqual(yard.join(.feast)?.parts, ["t5": 100, "c1": 100])
        let done = try yard.light(.join(.feast)).get()
        XCTAssertEqual(done.paid, ["t5": 100, "c1": 100])
        XCTAssertEqual(yard.balance("c1"), 0)
        XCTAssertEqual(yard.balance("c2"), 401)
        XCTAssertEqual(yard.shot.tree.shows[.fireworks], [])
    }

    func test沒有自訂標籤慶典不開() {
        var yard = TreeYardSample(["t5": 600], customs: [])
        yard.raise("t5", count: 2)
        let cell = yard.join(.feast)
        XCTAssertEqual(cell?.state, .locked)
        XCTAssertEqual(cell?.waits, [TreeSample.node("", .learn, 1)])
        XCTAssertEqual(yard.light(.join(.feast)), .failure(.notOpen))
        XCTAssertTrue(yard.tree.isEmpty)
        XCTAssertEqual(yard.balance("t5"), 200)
        // 有自訂標籤但還沒蓋到第二棟：等的是它的那一棟
        var other = TreeYardSample(["t5": 600])
        other.raise("t5", count: 2)
        XCTAssertEqual(other.join(.feast)?.waits, [TreeSample.node("c1", .learn, 1)])
    }

    // MARK: 7.1-9

    func test每條線照順序玩到底花掉五千四百二十餘額不是負的() throws {
        for typeId in TreeSample.presets + [TreeSample.custom] {
            var yard = TreeYardSample([typeId: TreeAnswerTable.lineTotal])
            var keys: [TreeKey] = []
            // 先把五棟蓋完再點旁邊的：折扣與半價都還沒學到，付的是原價
            for row in TreeRule.rows {
                if row > 0 {
                    try keys.append(yard.light(typeId, .learn, row).get().key)
                }
                XCTAssertTrue(try yard.start(typeId, tier: row + 1, at: row).get().finished)
                let stock = try XCTUnwrap(yard.shot.stocks.first { $0.id == typeId })
                XCTAssertGreaterThanOrEqual(stock.earned, stock.spent, typeId)
            }
            for row in TreeRule.rows {
                try keys.append(yard.light(typeId, .tech, row).get().key)
                try keys.append(yard.light(typeId, .rite, row).get().key)
                let stock = try XCTUnwrap(yard.shot.stocks.first { $0.id == typeId })
                XCTAssertGreaterThanOrEqual(stock.earned, stock.spent, typeId)
            }
            let line = try XCTUnwrap(yard.shot.tree.lines.first { $0.id == typeId })
            XCTAssertEqual(line.stock.spent, 5420, typeId)
            XCTAssertEqual(line.stock.balance, 0, typeId)
            XCTAssertEqual(line.lit, 15, typeId)
            XCTAssertEqual(keys.count, 14, typeId)
            XCTAssertEqual(Tree.spent(yard.tree)[typeId], 2320, typeId)
            XCTAssertEqual(yard.shot.tree.ready, 0, typeId)
        }
    }

    // MARK: 7.1-10

    func test刪掉的標籤節點留著整個部落的效果照算沒有那一頁() {
        let custom = TreeSample.custom
        var yard = TreeYardSample(["t1": 100, custom: 3000])
        yard.raise(custom, count: 5)
        let keys = [
            TreeSample.key(custom, .tech, 1), TreeSample.key(custom, .tech, 4),
            TreeSample.key(custom, .rite, 1),
        ]
        yard.tree = TreeSample.log(keys)
        XCTAssertEqual(yard.shot.tree.lines.count, 6)
        TreeSample.remove(custom, from: &yard.state)
        let shot = yard.shot
        XCTAssertEqual(shot.tree.lines.map(\.id), TreeSample.presets)
        XCTAssertNil(shot.tree.cell(TreeSample.node(custom, .tech, 1)))
        XCTAssertEqual(yard.tree.nodes.count, 3)
        // 所有小東西只要 30 份還在；開的畫面還在；自己那條線的折扣也照算（付過了不沒收）
        XCTAssertEqual(shot.offers.first { $0.typeId == "t1" && $0.tier == 0 }?.cost, 30)
        XCTAssertEqual(shot.tree.shows[.petals], [custom])
        XCTAssertEqual(TreeEffects(yard.tree).cut(custom), 10)
        XCTAssertEqual(Tree.spent(yard.tree)[custom], 610)
        // 地上的房子照畫；那一頁沒了就不能再點
        XCTAssertEqual(yard.built(4)?.tier, 5)
        XCTAssertEqual(yard.light(custom, .tech, 0), .failure(.notOffered))
        XCTAssertEqual(yard.light(custom, .tech, 1), .failure(.alreadyDone))
    }
}

/// 拆與搬：開出的東西點過就不能拆、只能搬到空地（規格 1.8、7.1 第 8 條）。
final class TreeRootTests: XCTestCase {
    func test蓋好的房子開出同一排的技術祭典與下一棟的蓋法() {
        XCTAssertEqual(TribeLand.opens("t2", tier: 1), [
            TreeSample.node("t2", .tech, 0),
            TreeSample.node("t2", .rite, 0),
            TreeSample.node("t2", .learn, 1),
        ])
        XCTAssertEqual(TribeLand.opens("t2", tier: 5).count, 2)
        XCTAssertTrue(TribeLand.opens("t2", tier: 0).isEmpty)
        XCTAssertTrue(TribeLand.opens("t2", tier: 6).isEmpty)
    }

    func test開出的東西點過一顆就不能拆() throws {
        for branch in TreeBranch.allCases {
            var yard = TreeYardSample(["t2": 200])
            _ = try yard.start("t2", tier: 1, at: 0).get()
            XCTAssertEqual(yard.built(0)?.isRooted, false)
            XCTAssertEqual(yard.built(0)?.opens.count, 3)
            _ = try yard.light("t2", branch, branch == .learn ? 1 : 0).get()
            XCTAssertEqual(yard.built(0)?.isRooted, true, branch.rawValue)
            XCTAssertEqual(yard.clear(at: 0), .failure(.rooted), branch.rawValue)
            XCTAssertEqual(yard.plots.count, 1)
            XCTAssertEqual(yard.tree.nodes.count, 1)
        }
    }

    func test沒點過照舊全退工地隨時可以放棄小東西照拆() throws {
        var yard = TreeYardSample(["t2": 400])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(try yard.clear(at: 0).get().moved, 100)
        _ = try yard.start("t2", tier: 0, at: 2).get()
        XCTAssertEqual(try yard.clear(at: 2).get().moved, 50)
        XCTAssertEqual(yard.balance("t2"), 400)
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.light("t2", .learn, 1).get()
        // 剩 250：第二棟（300 份）停在工地
        _ = try yard.start("t2", tier: 2, at: 1).get()
        // 後面有工地：先說要拆後面的；工地放棄之後才輪到「點過了不能拆」
        XCTAssertEqual(yard.clear(at: 0), .failure(.laterFirst))
        XCTAssertEqual(yard.built(1)?.isRooted, false)
        XCTAssertEqual(try yard.clear(at: 1).get().moved, 250)
        XCTAssertEqual(yard.clear(at: 0), .failure(.rooted))
        XCTAssertEqual(yard.balance("t2"), 250)
        XCTAssertEqual(yard.plots.count, 1)
    }

    func test搬到空地不扣物資別的地方不能搬() throws {
        var yard = TreeYardSample(["t2": 200])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.light("t2", .tech, 0).get()
        _ = try yard.start("t2", tier: 0, at: 3).get()
        let before = try XCTUnwrap(yard.plots[0])
        XCTAssertEqual(yard.move(from: 0, to: 3), .failure(.taken))
        XCTAssertEqual(yard.move(from: 1, to: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.move(from: 0, to: 12), .failure(.locked(.farming)))
        XCTAssertEqual(yard.move(from: 0, to: 36), .failure(.outOfRange))
        XCTAssertEqual(yard.move(from: -1, to: 5), .failure(.outOfRange))
        XCTAssertEqual(yard.plots[0], before)
        let done = try yard.move(from: 0, to: 5).get()
        XCTAssertEqual(done.deed, .moved)
        XCTAssertEqual(done.plot, 5)
        XCTAssertEqual(done.moved, 0)
        XCTAssertFalse(done.finished)
        XCTAssertNil(yard.plots[0])
        XCTAssertEqual(yard.plots[5], before)
        XCTAssertEqual(yard.balance("t2"), 30)
        // 搬過去還是點過的那一棟：照樣不能拆、可以再搬
        XCTAssertEqual(yard.built(5)?.isRooted, true)
        XCTAssertEqual(yard.clear(at: 5), .failure(.rooted))
        XCTAssertEqual(try yard.move(from: 5, to: 0).get().plot, 0)
    }
}
