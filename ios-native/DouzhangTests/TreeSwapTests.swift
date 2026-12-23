@testable import Douzhang
import XCTest

/// 換物資：學會以物易物才有，2 份換 1 份，每換一次記一筆（規格 1.7、7.1 第 7 條）。
final class TreeSwapTests: XCTestCase {
    private let market = TreeSample.key("t1", .tech, 4)

    /// 穀子有這麼多份、已經學會以物易物（那一顆算成沒花物資，數字好看）。
    private func trader(_ grain: Int) -> TreeYardSample {
        var yard = TreeYardSample(["t1": grain])
        yard.tree.nodes[market.text] = TreeBuy(parts: [:], time: yard.now)
        return yard
    }

    func test二份換一份記一筆() throws {
        var yard = trader(25)
        XCTAssertEqual(yard.shot.tree.swapRate, 2)
        let done = try yard.swap(from: "t1", into: "t2", got: 10).get()
        XCTAssertEqual(done.key, market)
        XCTAssertEqual(done.paid, ["t1": 20])
        XCTAssertEqual(yard.balance("t1"), 5)
        XCTAssertEqual(yard.balance("t2"), 10)
        let stamp = try XCTUnwrap(TreeRule.stamp(yard.now))
        let kept = TreeSwap(from: "t1", into: "t2", gave: 20, got: 10)
        XCTAssertEqual(yard.tree.swaps, [String(stamp): kept])
        XCTAssertEqual(TreeRule.swapLot, 10)
    }

    func test不夠不動() {
        var yard = trader(19)
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: 10), .failure(.short(need: 1)))
        XCTAssertTrue(yard.tree.swaps.isEmpty)
        XCTAssertEqual(yard.balance("t1"), 19)
        XCTAssertEqual(yard.balance("t2"), 0)
    }

    func test還沒學會以物易物不能換() {
        var yard = TreeYardSample(["t1": 100])
        XCTAssertNil(yard.shot.tree.swapRate)
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: 10), .failure(.notOpen))
        XCTAssertTrue(yard.tree.isEmpty)
    }

    func test同一種不在的標籤份數不對都不換() {
        var yard = trader(100)
        XCTAssertEqual(yard.swap(from: "t1", into: "t1", got: 10), .failure(.notOffered))
        XCTAssertEqual(yard.swap(from: "t1", into: "gone", got: 10), .failure(.notOffered))
        XCTAssertEqual(yard.swap(from: "gone", into: "t1", got: 10), .failure(.notOffered))
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: 0), .failure(.notOffered))
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: -5), .failure(.notOffered))
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: 100_001), .failure(.notOffered))
        XCTAssertTrue(yard.tree.swaps.isEmpty)
    }

    func test同一毫秒再換一次鍵往後挪一() throws {
        var yard = trader(100)
        _ = try yard.swap(from: "t1", into: "t2", got: 10).get()
        _ = try yard.swap(from: "t1", into: "t3", got: 10).get()
        let stamp = try XCTUnwrap(TreeRule.stamp(yard.now))
        XCTAssertEqual(yard.tree.swaps.keys.sorted(), [String(stamp), String(stamp + 1)])
        XCTAssertEqual(yard.tree.swaps[String(stamp + 1)]?.into, "t3")
        XCTAssertEqual(yard.balance("t1"), 60)
    }

    func test滿兩千筆回full() {
        var yard = trader(100)
        XCTAssertEqual(TreeRule.swapsMax, 2000)
        // 顏料換木頭的舊紀錄：不動穀子
        for number in 1 ... TreeRule.swapsMax {
            yard.tree.swaps[String(number)] = TreeSwap(from: "t3", into: "t4", gave: 2, got: 1)
        }
        XCTAssertEqual(yard.swap(from: "t1", into: "t2", got: 10), .failure(.full))
        XCTAssertEqual(yard.tree.swaps.count, TreeRule.swapsMax)
        yard.tree.swaps["1"] = nil
        XCTAssertNotNil(try? yard.swap(from: "t1", into: "t2", got: 10).get())
    }

    func test餘額是進來的減出去的換來的可以再換出去() throws {
        var yard = trader(100)
        _ = try yard.swap(from: "t1", into: "t2", got: 10).get()
        yard.now += 1
        _ = try yard.swap(from: "t2", into: "t3", got: 5).get()
        let stocks = yard.shot.stocks
        let grain = try XCTUnwrap(stocks.first { $0.id == "t1" })
        XCTAssertEqual([grain.earned, grain.spent, grain.balance], [100, 20, 80])
        let stone = try XCTUnwrap(stocks.first { $0.id == "t2" })
        XCTAssertEqual([stone.earned, stone.spent, stone.balance], [10, 10, 0])
        XCTAssertEqual(yard.balance("t3"), 5)
        XCTAssertEqual(Tree.spent(yard.tree), ["t1": 20, "t2": 10])
        XCTAssertEqual(Tree.swapped(yard.tree), ["t2": 10, "t3": 5])
        // 換來的進那一種的倉庫：小東西 50 份，還差 45
        XCTAssertEqual(yard.start("t3", tier: 0, at: 0), .failure(.short(need: 45)))
    }
}
