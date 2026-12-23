@testable import Douzhang
import XCTest

/// 讀進來的地塊先清理：壞掉的丟掉或修好，重複的留前面那一塊。
final class TribeCleanTests: XCTestCase {
    private func raw(_ typeId: String, _ tier: Int, _ paid: Int, done: Millis? = nil) -> TribePlot {
        TribePlot(typeId: typeId, tier: tier, paid: paid, startedAt: 1000, doneAt: done)
    }

    func test位置標籤第幾棟不對的丟掉() {
        let cleaned = TribeLand.clean([
            -1: raw("t1", 0, 50),
            36: raw("t1", 0, 50),
            0: raw("", 0, 50),
            1: raw("t1", 6, 50),
            2: raw("t1", -1, 50),
            3: raw("t1", 0, 50, done: 2000),
        ])
        XCTAssertEqual(cleaned, [3: raw("t1", 0, 50, done: 2000)])
    }

    func test付的份數夾在零到價錢付滿的補上蓋好的時刻() {
        let cleaned = TribeLand.clean([
            0: raw("t1", 1, -20),
            1: raw("t2", 1, 999),
            2: raw("t3", 1, 300),
            3: raw("t4", 1, 60, done: 2000),
        ])
        XCTAssertEqual(cleaned[0], raw("t1", 1, 0))
        XCTAssertEqual(cleaned[1], raw("t2", 1, 100, done: 1000))
        XCTAssertEqual(cleaned[2], raw("t3", 1, 100, done: 1000))
        // 沒付滿卻記了蓋好：照份數算，還在蓋
        XCTAssertEqual(cleaned[3], raw("t4", 1, 60))
    }

    func test以前第一棟付三百的夾成一百多的回倉庫() {
        let cleaned = TribeLand.clean([0: raw("t2", 1, 300, done: 2000)])
        XCTAssertEqual(cleaned, [0: raw("t2", 1, 100, done: 2000)])
        let shot = TribeSample.shot(TribeSample.have(["t2": 300]), plots: cleaned)
        XCTAssertEqual(shot.stocks.first { $0.id == "t2" }?.balance, 200)
        XCTAssertEqual(TribeSample.built(shot.plots[0])?.isDone, true)
        // 蓋到一半、已經超過新價錢的：直接算蓋好，時刻用動工那一刻
        let site = TribeLand.clean([0: raw("t2", 1, 220)])
        XCTAssertEqual(site, [0: raw("t2", 1, 100, done: 1000)])
    }

    /// 12-24 後四棟從 900／2400／4800／9600 降成 300／600／900／1200（規格第 3 節那張表）。
    func test後四棟降價多付的回倉庫超過新價錢的工地直接蓋好() {
        let cleaned = TribeLand.clean([
            0: raw("t2", 1, 100, done: 2000),
            1: raw("t2", 2, 900, done: 2000),
            2: raw("t3", 3, 2400, done: 2000),
            3: raw("t1", 4, 4800, done: 2000),
            4: raw("t1", 5, 9600, done: 2000),
            5: raw("t1", 0, 50, done: 2000),
            // 還在蓋的：沒超過新價錢的不動；超過的直接蓋好，時刻用動工那一刻
            6: raw("t4", 3, 500),
            7: raw("t5", 3, 700),
        ])
        XCTAssertEqual((0 ... 5).map { cleaned[$0]?.paid }, [100, 300, 600, 900, 1200, 50])
        XCTAssertTrue((0 ... 5).allSatisfy { cleaned[$0]?.doneAt == 2000 })
        XCTAssertEqual(cleaned[6], raw("t4", 3, 500))
        XCTAssertEqual(cleaned[7], raw("t5", 3, 600, done: 1000))
        // 舊地塊不補價錢那一欄；同一份清兩次一樣
        XCTAssertTrue(cleaned.values.allSatisfy { $0.cost == nil })
        XCTAssertEqual(TribeLand.clean(cleaned), cleaned)
        // 多付的自己回到餘額：第 2 棟回 600、第 3 棟回 1800、超過的工地回 100
        let state = TribeSample.have(["t2": 1000, "t3": 2400, "t5": 700])
        let stocks = TribeSample.shot(state, plots: cleaned).stocks
        XCTAssertEqual(stocks.first { $0.id == "t2" }?.balance, 600)
        XCTAssertEqual(stocks.first { $0.id == "t3" }?.balance, 1800)
        XCTAssertEqual(stocks.first { $0.id == "t5" }?.balance, 100)
    }

    /// 地圖收起來了（12-24）：九種新建築讀進來一律丟掉，付的明細跟著不見，物資回到各自的標籤。
    func test地圖的建築丟掉付的物資回到各自的標籤() {
        let coop = TribePlot(
            typeId: CraftKind.coop.typeId,
            tier: TribeLand.craftTier,
            paid: CraftKind.coop.cost,
            startedAt: 1000,
            doneAt: 1000,
            parts: ["t1": 50, "t2": 30]
        )
        let small = raw("t1", 0, 50, done: 2000)
        let state = TribeSample.have(["t1": 120, "t2": 40])
        // 還沒清理（沒掛的地圖當場蓋的）：照明細扣
        let before = TribeSample.shot(state, plots: [3: coop, 4: small]).stocks
        XCTAssertEqual(before.prefix(2).map(\.balance), [20, 10])
        let cleaned = TribeLand.clean([3: coop, 4: small])
        XCTAssertEqual(cleaned, [4: small])
        let after = TribeSample.shot(state, plots: cleaned).stocks
        XCTAssertEqual(after.prefix(2).map(\.balance), [70, 40])
        for kind in CraftKind.allCases {
            XCTAssertNil(TribeLand.cost(kind.typeId, tier: TribeLand.craftTier), kind.rawValue)
        }
    }

    func test小東西沒付滿的丟掉() {
        let cleaned = TribeLand.clean([
            0: raw("t1", 0, 49),
            1: raw("t1", 0, 50),
            2: raw("t1", 0, 80),
        ])
        let kept = raw("t1", 0, 50, done: 1000)
        XCTAssertEqual(cleaned, [1: kept, 2: kept])
    }

    func test同一棟兩次與第二個工地留前面的缺一棟的照留() {
        let cleaned = TribeLand.clean([
            5: raw("t1", 1, 300),
            2: raw("t1", 1, 300),
            7: raw("t2", 1, 10),
            9: raw("t2", 2, 10),
            // 別條線的工地不相干
            10: raw("t3", 1, 10),
            // 有第 2 棟沒有第 1 棟：不沒收
            11: raw("t4", 2, 900),
        ])
        XCTAssertEqual(cleaned.keys.sorted(), [2, 7, 10, 11])
        // 之後動工先補缺的那一棟
        let stocks = TribeLand.stocks(TribeSample.have(["t4": 10]), plots: cleaned)
        let offers = TribeLand.offers(stocks: stocks, plots: cleaned)
        XCTAssertEqual(offers.filter { $0.typeId == "t4" }.map(\.tier), [1, 0])
        // 再清一次不會變
        XCTAssertEqual(TribeLand.clean(cleaned), cleaned)
    }
}
