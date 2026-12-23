@testable import Douzhang
import XCTest

/// 價錢：表上每一格、折扣、半價、小東西，與動工那一刻記下的價錢（規格 7.1 第 2、3、4 條）。
final class TreePriceTests: XCTestCase {
    func test價錢表每一格() {
        XCTAssertEqual(TribeRule.houseCosts, [100, 300, 600, 900, 1200])
        XCTAssertEqual(TreeRule.learnCosts, [0, 50, 80, 120, 150])
        XCTAssertEqual(TreeRule.techCosts, [40, 120, 220, 320, 400])
        XCTAssertEqual(TreeRule.riteCosts, [30, 90, 160, 240, 300])
        // 跟原型同一組
        XCTAssertEqual(TribeRule.houseCosts, TreeAnswerTable.build)
        XCTAssertEqual(TreeRule.learnCosts, TreeAnswerTable.learn)
        XCTAssertEqual(TreeRule.techCosts, TreeAnswerTable.tech)
        XCTAssertEqual(TreeRule.riteCosts, TreeAnswerTable.rite)
        XCTAssertEqual(TribeRule.smallCost, TreeAnswerTable.small)
        XCTAssertEqual(TreeRule.cutMost, TreeAnswerTable.cutMost)
        XCTAssertEqual(TribeRule.folkMax, TreeAnswerTable.folkMax)
        XCTAssertEqual(TreeRule.cost(TreeKey.join(.feast)), 200)
        XCTAssertEqual(TreeRule.cost(TreeSample.node("t1", .tech, 2)), 220)
        XCTAssertNil(TreeRule.cost(TreeSample.node("t1", .tech, 5)))
        let sides = TreeRule.learnCosts + TreeRule.techCosts + TreeRule.riteCosts
        XCTAssertEqual((TribeRule.houseCosts + sides).reduce(0, +), 5420)
        XCTAssertEqual(TreeAnswerTable.lineTotal, 5420)
    }

    func test折扣之後的房子價錢無條件進位夾在三成() {
        XCTAssertEqual(Set(TreeAnswerTable.cuts.keys), [0, 5, 10, 15, 20, 25, 30])
        for (rate, want) in TreeAnswerTable.cuts {
            let got = TribeRule.houseCosts.map { TreeRule.cut($0, by: rate) }
            XCTAssertEqual(got, want, "便宜 \(rate)%")
        }
        XCTAssertEqual(TreeRule.cut(1200, by: 45), 840)
        XCTAssertEqual(TreeRule.cut(1200, by: -10), 1200)
        // 進位：99 份便宜一成是 89.1，收 90
        XCTAssertEqual(TreeRule.cut(99, by: 10), 90)
    }

    func test自己的所有線的合的折扣加起來() {
        let earth = TreeSample.key("t1", .tech, 1)
        let steel = TreeSample.key("t2", .tech, 4)
        let sky = TreeSample.key("t4", .tech, 4)
        XCTAssertEqual(TreeEffects(TreeLog()).cut("t1"), 0)
        XCTAssertEqual(TreeEffects(TreeSample.log([earth])).cut("t1"), 10)
        XCTAssertEqual(TreeEffects(TreeSample.log([earth])).cut("t2"), 0)
        XCTAssertEqual(TreeEffects(TreeSample.log([earth, steel])).cut("t1"), 15)
        XCTAssertEqual(TreeEffects(TreeSample.log([earth, steel, sky])).cut("t1"), 20)
        let most = TreeEffects(TreeSample.log([earth, steel, sky, .join(.plow)]))
        XCTAssertEqual(most.cut("t1"), 25)
        // 犁只給大地與鍛造；別的線只有所有線的那兩顆
        XCTAssertEqual(most.cut("t2"), 15)
        XCTAssertEqual(most.cut("t3"), 10)
        XCTAssertEqual(most.cut(TreeSample.custom), 10)
        XCTAssertEqual(most.buildCost("t1", tier: 5), 900)
        XCTAssertEqual(most.buildCost("t3", tier: 2), 270)
        XCTAssertNil(most.buildCost("t1", tier: 6))
    }

    func test學蓋法半價自己的與所有線的不疊() {
        let mold = TreeSample.key("t2", .tech, 2)
        let books = TreeSample.key("t3", .tech, 4)
        let rows = TreeRule.rows
        func learn(_ keys: [TreeKey], _ typeId: String) -> [Int] {
            let effects = TreeEffects(TreeSample.log(keys))
            return rows.map { effects.cost(TreeSample.node(typeId, .learn, $0)) ?? -1 }
        }
        XCTAssertEqual(learn([], "t2"), TreeAnswerTable.learn)
        XCTAssertEqual(learn([mold], "t2"), TreeAnswerTable.halves)
        XCTAssertEqual(learn([mold], "t1"), TreeAnswerTable.learn)
        XCTAssertEqual(learn([books], "t1"), TreeAnswerTable.halves)
        XCTAssertEqual(learn([mold, books], "t2"), TreeAnswerTable.halves)
        XCTAssertEqual(TreeAnswerTable.halves, [0, 25, 40, 60, 75])
        // 技術與祭典不打折
        let effects = TreeEffects(TreeSample.log([mold, books]))
        XCTAssertEqual(effects.cost(TreeSample.node("t2", .tech, 3)), 320)
        XCTAssertEqual(effects.cost(TreeSample.node("t2", .rite, 3)), 240)
    }

    func test小東西學了自己那顆或所有小東西就是三十() throws {
        let own = TreeEffects(TreeSample.log([TreeSample.key("t2", .tech, 0)]))
        XCTAssertEqual(own.small("t2"), 30)
        XCTAssertEqual(own.small("t1"), 50)
        let wide = TreeEffects(TreeSample.log([TreeSample.key(TreeSample.custom, .tech, 4)]))
        XCTAssertEqual(wide.small("t1"), 30)
        XCTAssertEqual(wide.small(TreeSample.custom), 30)
        // 真的蓋：付 30、記下 30，拆掉退 30
        var yard = TreeYardSample(["t2": 40])
        yard.tree = TreeSample.log([TreeSample.key("t2", .tech, 0)])
        yard.tree.nodes[TreeSample.key("t2", .tech, 0).text]?.parts = [:]
        let done = try yard.start("t2", tier: 0, at: 0).get()
        XCTAssertEqual(done.moved, 30)
        XCTAssertEqual(yard.plots[0]?.cost, 30)
        XCTAssertEqual(yard.balance("t2"), 10)
        XCTAssertEqual(try yard.clear(at: 0).get().moved, 30)
        XCTAssertEqual(yard.balance("t2"), 40)
    }

    // MARK: 7.1-3

    func test動工記下當時的價錢之後學到折扣那一棟不變() throws {
        var yard = TreeYardSample(["t2": 1000])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.light("t2", .learn, 1).get()
        _ = try yard.start("t2", tier: 2, at: 1).get()
        _ = try yard.light("t2", .learn, 2).get()
        // 剩 470：第三棟原價 600，先送 470
        let site = try yard.start("t2", tier: 3, at: 2).get()
        XCTAssertEqual(site.built.cost, 600)
        XCTAssertNil(yard.plots[2]?.cost)
        XCTAssertEqual(yard.balance("t2"), 0)
        // 之後學到「便宜一成」：這一棟還是 600，下一棟才是新價錢
        yard.state = TreeSample.state(["t2": 1200])
        _ = try yard.light("t2", .tech, 1).get()
        XCTAssertEqual(yard.built(2)?.cost, 600)
        XCTAssertEqual(yard.built(2)?.canGive, 80)
        XCTAssertEqual(yard.shot.tree.lines.first { $0.id == "t2" }?.buildCosts[2], 540)
        // 不蓋了重蓋才是新價錢，記在地塊上
        XCTAssertEqual(try yard.clear(at: 2).get().moved, 470)
        let again = try yard.start("t2", tier: 3, at: 2).get()
        XCTAssertEqual(again.built.cost, 540)
        XCTAssertEqual(again.moved, 540)
        XCTAssertTrue(again.finished)
        XCTAssertEqual(yard.plots[2]?.cost, 540)
        XCTAssertEqual(yard.balance("t2"), 10)
    }

    func test打折蓋好的之後再學到別的折扣也不退() throws {
        var yard = TreeYardSample(["t1": 600])
        yard.raise("t1", count: 2)
        let keys = [TreeSample.key("t1", .tech, 1), TreeSample.key("t1", .learn, 2)]
        yard.tree = TreeSample.log(keys)
        // 節點算成沒花物資：這一條只看房子付多少
        yard.tree.nodes = yard.tree.nodes.mapValues { TreeBuy(parts: [:], time: $0.time) }
        yard.state = TreeSample.state(["t1": 940])
        let done = try yard.start("t1", tier: 3, at: 5).get()
        XCTAssertEqual(done.moved, 540)
        XCTAssertEqual(yard.balance("t1"), 0)
        // 再多一顆所有線的折扣：蓋好的那一棟付的還是 540
        yard.tree.nodes[TreeSample.key("t2", .tech, 4).text] = TreeBuy(parts: [:], time: yard.now)
        XCTAssertEqual(yard.built(5)?.cost, 540)
        XCTAssertEqual(yard.built(5)?.isDone, true)
        XCTAssertEqual(yard.balance("t1"), 0)
    }

    // MARK: 7.1-4

    func test還沒學會不能動工清單寫要先學哪一顆() throws {
        var yard = TreeYardSample(["t2": 400])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.start("t2", tier: 2, at: 1), .failure(.notOffered))
        XCTAssertEqual(yard.plots.count, 1)
        let offer = try XCTUnwrap(yard.shot.offers.first { $0.typeId == "t2" && $0.tier == 2 })
        XCTAssertEqual(offer.gate, TreeSample.node("t2", .learn, 1))
        XCTAssertFalse(offer.canStart)
        XCTAssertEqual(offer.cost, 300)
        _ = try yard.light("t2", .learn, 1).get()
        XCTAssertNil(yard.shot.offers.first { $0.typeId == "t2" && $0.tier == 2 }?.gate)
        XCTAssertTrue(try yard.start("t2", tier: 2, at: 1).get().deed == .started)
        // 第一棟、小東西開局就會
        XCTAssertNil(yard.shot.offers.first { $0.typeId == "t1" && $0.tier == 1 }?.gate)
    }

    func test地上有後面的房子視為學會不用補學() throws {
        // 改版前就蓋到第三棟的人：沒有任何節點
        var yard = TreeYardSample(["t2": 1100])
        yard.raise("t2", count: 3)
        XCTAssertEqual(yard.cell("t2", .learn, 1)?.state, .built)
        XCTAssertEqual(yard.cell("t2", .learn, 2)?.state, .built)
        XCTAssertEqual(yard.cell("t2", .learn, 3)?.state, .open)
        XCTAssertTrue(yard.tree.isEmpty)
        // 拆掉中間那一棟（壞資料、別台拆的）：地上還有第三棟，第二棟照樣會蓋
        yard.plots[1] = nil
        XCTAssertEqual(yard.cell("t2", .learn, 1)?.state, .learned)
        let offer = try XCTUnwrap(yard.shot.offers.first { $0.typeId == "t2" && $0.tier == 2 })
        XCTAssertNil(offer.gate)
        XCTAssertTrue(try yard.start("t2", tier: 2, at: 1).get().finished)
        // 第四棟還是要學
        XCTAssertEqual(yard.start("t2", tier: 4, at: 4), .failure(.notOffered))
    }
}
