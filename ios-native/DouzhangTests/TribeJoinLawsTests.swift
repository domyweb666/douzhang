@testable import Douzhang
import XCTest

/// 固定種子的骰子（跟 SyncLawsTests 同一個算法）：每次跑都是同一串，壞了才重現得出來。
private struct LandDice {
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

/// 擺法合併的性質：交換、冪等任意輸入都成立；結合只在清理沒有丟地塊時成立
/// （丟了會留下「拆掉」的記號，先後不同記號落在不同地方，再同步一輪就一樣）。
/// 每一份都帶著樹的狀態（節點、換物資）：那兩樣是取聯集，跟地塊各合各的，三條性質一樣要過。
final class TribeJoinLawsTests: XCTestCase {
    private let rounds = 400
    private let base = TribeSample.now
    /// 只用前幾塊地：同一塊地才常常撞在一起
    private let spots = 6

    // MARK: 造資料

    /// 一塊地上的東西。isLoose：兩條線隨便挑，不同的地會撞同一棟；不然每塊地自己一條線，清理不會丟。
    private func plot(_ index: Int, _ dice: inout LandDice, isLoose: Bool) -> TribePlot {
        let tier = dice.pick([0, 1, 2])
        let cost = TribeRule.cost(tier: tier) ?? TribeRule.smallCost
        let paid = tier == 0 ? cost : dice.pick([cost, 60])
        let time = base + dice.pick([0, 5])
        return TribePlot(
            typeId: isLoose ? dice.pick(["t1", "t2"]) : "p\(index)",
            tier: tier,
            paid: paid,
            startedAt: time,
            doneAt: paid >= cost ? time : nil
        )
    }

    /// 樹上點過的與換過的。鍵只有幾個：兩台才常常撞同一顆、同一筆，時刻與付的也常常不一樣。
    private func tree(_ dice: inout LandDice) -> TreeLog {
        var log = TreeLog()
        for key in ["learn:1:t1", "tech:0:t2", "join:plow"] where dice.pick([true, false]) {
            let parts = [dice.pick(["t1", "t2"]): dice.pick([30, 40])]
            log.nodes[key] = TreeBuy(parts: parts, time: base + dice.pick([0, 1, 2]))
        }
        for stamp in ["1000", "1001"] where dice.pick([true, false]) {
            let from = dice.pick(["t1", "t2"])
            let got = dice.pick([10, 20])
            log.swaps[stamp] = TreeSwap(
                from: from,
                into: from == "t1" ? "t2" : "t1",
                gave: got * TreeRule.swapRate,
                got: got
            )
        }
        return log
    }

    /// 一台手機上的一份（整理過的，跟真的小本子交出來的一樣）：每塊地可能沒意見、拆掉了、有東西。
    private func sheet(_ dice: inout LandDice, isLoose: Bool = true) -> TribeSheet {
        var sheet = TribeSheet()
        for index in 0 ..< spots {
            let mark = base + dice.pick([0, 1, 1, 2, 3])
            switch dice.pick([0, 1, 2, 3]) {
            case 0:
                continue
            case 1:
                sheet.marks[index] = mark
            default:
                sheet.plots[index] = plot(index, &dice, isLoose: isLoose)
                sheet.marks[index] = mark
            }
        }
        sheet.tree = tree(&dice)
        return TribeJoin.settled(sheet)
    }

    private func merged(_ one: TribeSheet, _ two: TribeSheet) -> TribeSheet {
        TribeJoin.merged(one, [two])
    }

    // MARK: 性質

    func test交換() {
        var dice = LandDice(seed: 11)
        for round in 0 ..< rounds {
            let one = sheet(&dice)
            let two = sheet(&dice)
            XCTAssertEqual(merged(one, two), merged(two, one), "第 \(round) 輪")
        }
    }

    func test冪等合過的再合一次不變() {
        var dice = LandDice(seed: 12)
        for round in 0 ..< rounds {
            let one = sheet(&dice)
            let two = sheet(&dice)
            XCTAssertEqual(TribeJoin.merged(one, []), one, "第 \(round) 輪")
            XCTAssertEqual(merged(one, one), one, "第 \(round) 輪")
            let both = merged(one, two)
            XCTAssertEqual(merged(both, two), both, "第 \(round) 輪")
            XCTAssertEqual(merged(both, one), both, "第 \(round) 輪")
            XCTAssertEqual(merged(both, both), both, "第 \(round) 輪")
        }
    }

    func test清理不丟地塊時結合也成立() {
        var dice = LandDice(seed: 13)
        for round in 0 ..< rounds {
            let one = sheet(&dice, isLoose: false)
            let two = sheet(&dice, isLoose: false)
            let three = sheet(&dice, isLoose: false)
            let left = merged(merged(one, two), three)
            XCTAssertEqual(left, merged(one, merged(two, three)), "第 \(round) 輪")
            XCTAssertEqual(left, TribeJoin.merged(one, [two, three]), "第 \(round) 輪")
        }
    }

    /// 真的同步是每台一次讀另外兩台的檔。三台輪流拉一輪就一樣，再拉一輪不變。
    func test三台輪流拉兩輪之後每台一樣() {
        var dice = LandDice(seed: 14)
        for round in 0 ..< rounds {
            var phones = [sheet(&dice), sheet(&dice), sheet(&dice)]
            for turn in 0 ..< phones.count * 2 {
                let mine = turn % phones.count
                let others = phones.indices.filter { $0 != mine }.map { phones[$0] }
                phones[mine] = TribeJoin.merged(phones[mine], others)
                if turn == phones.count - 1 {
                    XCTAssertEqual(phones[0], phones[1], "第 \(round) 輪")
                    XCTAssertEqual(phones[1], phones[2], "第 \(round) 輪")
                }
            }
            let settled = phones[0]
            XCTAssertEqual(phones, [settled, settled, settled], "第 \(round) 輪")
        }
    }
}
