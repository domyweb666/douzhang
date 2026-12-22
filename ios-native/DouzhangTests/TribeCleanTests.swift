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
