@testable import Douzhang
import XCTest

/// 固定種子的骰子（跟 TribeJoinLawsTests 同一個算法）：每次跑都是同一串，壞了才重現得出來。
private struct TreeDice {
    var seed: UInt64

    mutating func roll() -> UInt64 {
        seed &+= 0x9E37_79B9_7F4A_7C15
        var mix = seed
        mix = (mix ^ (mix >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mix = (mix ^ (mix >> 27)) &* 0x94D0_49BB_1331_11EB
        return mix ^ (mix >> 31)
    }

    mutating func pick<Value>(_ list: [Value]) -> Value {
        list[Int(roll() % UInt64(list.count))]
    }
}

/// 幾台的樹合成一份：節點與換物資的紀錄都取聯集，同一個鍵兩邊不同就每台挑到同一筆
/// （規格 2.2、7.2 第 1、2 條）。
final class TreeJoinTests: XCTestCase {
    private let rounds = 200
    private let base = TribeSample.now
    /// 鍵故意只有幾個：兩台才常常撞在同一顆上。最後兩個是不認得的（比自己新的版本點的）
    private let keys = [
        "learn:1:t1", "tech:0:t1", "rite:2:t2", "join:plow", "spell:1:t1", "learn:9:t1",
    ]

    // MARK: 造資料

    private func log(_ dice: inout TreeDice) -> TreeLog {
        var log = TreeLog()
        for key in keys where dice.pick([true, false]) {
            let parts = dice.pick([["t1": 30], ["t1": 20, "t2": 10], [:]])
            log.nodes[key] = TreeBuy(parts: parts, time: base + dice.pick([0, 1, 5]))
        }
        for stamp in 1 ... 4 where dice.pick([true, false]) {
            let got = dice.pick([1, 10])
            let into = dice.pick(["t2", "t3"])
            log.swaps[String(stamp)] = TreeSwap(from: "t1", into: into, gave: got * 2, got: got)
        }
        return TreeJoin.settled(log)
    }

    private func merged(_ one: TreeLog, _ two: TreeLog) -> TreeLog {
        TreeJoin.merged(one, [two])
    }

    // MARK: 7.2-1 性質

    func test交換() {
        var dice = TreeDice(seed: 21)
        for round in 0 ..< rounds {
            let one = log(&dice)
            let two = log(&dice)
            XCTAssertEqual(merged(one, two), merged(two, one), "第 \(round) 輪")
        }
    }

    func test結合() {
        var dice = TreeDice(seed: 22)
        for round in 0 ..< rounds {
            let one = log(&dice)
            let two = log(&dice)
            let three = log(&dice)
            let left = merged(merged(one, two), three)
            XCTAssertEqual(left, merged(one, merged(two, three)), "第 \(round) 輪")
            XCTAssertEqual(left, TreeJoin.merged(one, [two, three]), "第 \(round) 輪")
        }
    }

    func test冪等合過的再合一次不變而且兩邊的鍵都在() {
        var dice = TreeDice(seed: 23)
        for round in 0 ..< rounds {
            let one = log(&dice)
            let two = log(&dice)
            XCTAssertEqual(TreeJoin.merged(one, []), one, "第 \(round) 輪")
            XCTAssertEqual(merged(one, one), one, "第 \(round) 輪")
            let both = merged(one, two)
            XCTAssertEqual(merged(both, two), both, "第 \(round) 輪")
            XCTAssertEqual(merged(both, one), both, "第 \(round) 輪")
            let nodes = Set(one.nodes.keys).union(two.nodes.keys)
            XCTAssertEqual(Set(both.nodes.keys), nodes, "第 \(round) 輪")
            let swaps = Set(one.swaps.keys).union(two.swaps.keys)
            XCTAssertEqual(Set(both.swaps.keys), swaps, "第 \(round) 輪")
        }
    }

    /// 整份擺法一起合（真的同步走的路）：帶著樹，交換與冪等照樣成立。
    func test擺法帶著樹一起合也不看先後() {
        var dice = TreeDice(seed: 24)
        for round in 0 ..< rounds {
            var one = TribeSheet(tree: log(&dice))
            var two = TribeSheet(tree: log(&dice))
            one.plots[0] = TribeSample.plot("t1", tier: 1)
            one.marks[0] = base + dice.pick([0, 3])
            two.plots[1] = TribeSample.plot("t2", tier: 0)
            two.marks[1] = base + 1
            let both = TribeJoin.merged(one, [two])
            XCTAssertEqual(both, TribeJoin.merged(two, [one]), "第 \(round) 輪")
            XCTAssertEqual(TribeJoin.merged(both, [one, two]), both, "第 \(round) 輪")
            // 地塊、節點、換物資各合各的
            XCTAssertEqual(both.plots.keys.sorted(), [0, 1], "第 \(round) 輪")
            XCTAssertEqual(both.tree, TreeJoin.merged(one.tree, [two.tree]), "第 \(round) 輪")
        }
    }

    // MARK: 7.2-2

    func test兩台各點同一顆只留一筆早的贏物資一份都不扣() {
        var phone = TreeYardSample(["t2": 200])
        phone.raise("t2", count: 1)
        var tablet = phone
        tablet.now = phone.now + 5
        phone.light("t2", .tech, 0)
        tablet.light("t2", .tech, 0)
        tablet.light("t2", .rite, 0)
        let both = merged(phone.tree, tablet.tree)
        XCTAssertEqual(both, merged(tablet.tree, phone.tree))
        XCTAssertEqual(both.nodes.count, 2)
        XCTAssertEqual(both.nodes["tech:0:t2"]?.time, phone.now)
        // 點過的全退：只剩房子的 100
        phone.tree = both
        XCTAssertEqual(phone.balance("t2"), 100)
    }

    func test同一刻點同一顆付的不一樣每台挑到同一筆() {
        let full = TreeLog(nodes: ["learn:1:t1": TreeBuy(parts: ["t1": 50], time: base)])
        let half = TreeLog(nodes: ["learn:1:t1": TreeBuy(parts: ["t1": 25], time: base)])
        XCTAssertEqual(merged(full, half), merged(half, full))
        let kept = merged(full, half)
        XCTAssertTrue(kept == full || kept == half)
        // 時刻帶小數的先取整毫秒才比
        let late = TreeLog(nodes: ["learn:1:t1": TreeBuy(parts: ["t1": 25], time: base + 0.9)])
        XCTAssertEqual(merged(full, late).nodes["learn:1:t1"]?.time, base)
    }

    func test同一毫秒兩台各換一筆只留一筆物資沒少() {
        let one = TreeLog(swaps: ["5": TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)])
        let two = TreeLog(swaps: ["5": TreeSwap(from: "t1", into: "t3", gave: 2, got: 1)])
        let both = merged(one, two)
        XCTAssertEqual(both, merged(two, one))
        XCTAssertEqual(both.swaps.count, 1)
        let kept = both.swaps["5"]
        XCTAssertTrue(kept == one.swaps["5"] || kept == two.swaps["5"])
        // 沒留的那一筆，給的拿的都不算
        let flow = GroveTally(Store.blank(), sheet: TribeSheet(tree: both)).flow
        XCTAssertEqual(flow.out[.grain], kept?.gave)
        XCTAssertEqual(flow.into.values.reduce(0, +), kept?.got)
    }

    func test合起來點過的不沒收也不扣餘額不夠顯示零() {
        // 以前兩台離線各點一顆：一台技術（40）、一台祭典（30）
        var yard = TreeYardSample(["t2": 160])
        yard.raise("t2", count: 1)
        let one = TreeSample.log([TreeSample.key("t2", .tech, 0)])
        let two = TreeSample.log([TreeSample.key("t2", .rite, 0)])
        yard.tree = merged(one, two)
        // 點過的還在，付的全退：只剩房子的 100
        XCTAssertEqual(yard.balance("t2"), 60)
        XCTAssertEqual(yard.shot.stock("t2")?.spent, 100)
        XCTAssertEqual(yard.cell("t2", .tech, 0)?.state, .done)
        XCTAssertEqual(yard.cell("t2", .rite, 0)?.state, .done)
        // 紀錄變少：顯示零，之後賺的先補洞
        yard.state = TreeSample.state(["t2": 90])
        XCTAssertEqual(yard.balance("t2"), 0)
        yard.state = TreeSample.state(["t2": 105])
        XCTAssertEqual(yard.balance("t2"), 5)
    }

    func test節點在它要的房子不在節點留著效果照算() {
        var yard = TreeYardSample(["t1": 300])
        let keys = [TreeSample.key("t1", .tech, 1), TreeSample.key("t1", .learn, 2)]
        yard.tree = TreeSample.log(keys)
        XCTAssertTrue(yard.plots.isEmpty)
        XCTAssertEqual(yard.cell("t1", .tech, 1)?.state, .done)
        XCTAssertEqual(yard.shot.tree.lines.first?.buildCosts, TreeAnswerTable.cuts[10])
        XCTAssertEqual(yard.shot.tree.lines.first?.lit, 1)
        // 學過的蓋法也還在：蓋回第二棟之後第三棟不用再學
        yard.raise("t1", count: 2)
        XCTAssertEqual(yard.cell("t1", .learn, 2)?.state, .learned)
    }

    func test擺法空不空連樹一起看() {
        XCTAssertTrue(TribeSheet().isEmpty)
        XCTAssertTrue(TreeLog().isEmpty)
        let lit = TreeSample.log([TreeSample.key("t1", .tech, 0)])
        XCTAssertFalse(TribeSheet(tree: lit).isEmpty)
        let swapped = TreeLog(swaps: ["5": TreeSwap(from: "t1", into: "t2", gave: 2, got: 1)])
        XCTAssertFalse(TribeSheet(tree: swapped).isEmpty)
    }
}
