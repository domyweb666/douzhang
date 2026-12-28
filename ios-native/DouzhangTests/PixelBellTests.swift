@testable import Douzhang
import XCTest

/// 鈴響時的純算（介面改版 DD4、12-25 改成跟計時中同一個畫面）：這趟收下換到什麼、
/// 收下之後倉庫有幾份、新加的那幾句字。
final class PixelBellTests: XCTestCase {
    private let noon = Moment.local(2026, 11, 3, 12)

    private func ringing(len: Double, flow: Double = 0) -> FocusRun {
        var trip = FocusRun(
            typeId: "t2",
            len: len,
            startedAt: noon,
            endAt: noon + (len + flow) * Moment.minute
        )
        trip.flowMin = flow
        trip.flowed = flow > 0
        return trip
    }

    // MARK: 這趟換到什麼

    func test收下之後倉庫是進來的加這趟減出去的() {
        XCTAssertEqual(PixelBellMath.stockAfter(earned: 125, spent: 0, amount: 25), 150)
        XCTAssertEqual(PixelBellMath.stockAfter(earned: 125, spent: 100, amount: 25), 50)
        // 紀錄變少之後出去的比進來的多：不會是負的
        XCTAssertEqual(PixelBellMath.stockAfter(earned: 10, spent: 100, amount: 25), 0)
        XCTAssertEqual(PixelBellMath.stockAfter(earned: 10, spent: 0, amount: -5), 10)
    }

    func test一分鐘換一份延長的那一段也算() {
        let blank = Store.blank()
        let plain = PixelBellGain.find(blank, run: ringing(len: 25), tree: TreeLog(), stocks: [])
        XCTAssertEqual(plain?.amount, 25)
        XCTAssertEqual(plain?.goods, TribeRule.goods(TribeRule.god("t2")))
        XCTAssertNil(plain?.stock)
        let longer = PixelBellGain.find(
            blank,
            run: ringing(len: 25, flow: 15),
            tree: TreeLog(),
            stocks: []
        )
        XCTAssertEqual(longer?.amount, 40)
    }

    func test有那個標籤的倉庫就算出收下之後幾份() {
        let blank = Store.blank()
        let stock = TribeStock(
            id: "t2",
            god: TribeRule.god("t2"),
            goods: TribeRule.goods(TribeRule.god("t2")),
            tagName: Machine.typeOf(blank, "t2").name,
            color: Machine.typeOf(blank, "t2").color,
            earned: 125,
            spent: 0,
            balance: 125
        )
        let trip = ringing(len: 25)
        let found = PixelBellGain.find(blank, run: trip, tree: TreeLog(), stocks: [stock])
        XCTAssertEqual(found?.stock, 150)
    }

    func test先裝缺的剩的照標籤加起來一樣多() {
        let found = PixelBellGain.find(
            Store.blank(),
            run: ringing(len: 25),
            tree: TreeLog(),
            stocks: [],
            loads: [GroveLoad(goods: .wood, upto: 15)]
        )
        XCTAssertEqual(found?.shares, [
            GroveShare(goods: .wood, amount: 15), GroveShare(goods: .stone, amount: 10),
        ])
        XCTAssertEqual(found?.amount, 25)
        XCTAssertNil(found?.stock)
    }

    func test今天的物資領完了就沒有這一塊() {
        var record = Store.blank()
        record.days[Machine.dayKey(of: ringing(len: 25))] = November.day(
            November.bean(3, 0, 0, len: 600, typeId: "t2")
        )
        XCTAssertNil(PixelBellGain.find(record, run: ringing(len: 25), tree: TreeLog(), stocks: []))
    }

    // MARK: 字

    func test新加的那幾句() {
        XCTAssertEqual(WordsPixelBell.plus(25), "+25")
        XCTAssertEqual(WordsPixelBell.gainLine(.stone, stock: 165), "石頭。收下之後倉庫有 165 份")
        XCTAssertEqual(WordsPixelBell.gainLine(.stone, stock: nil), "石頭")
        XCTAssertEqual(
            WordsPixelBell.tripLabel(tag: "專注", len: 25, flow: 0),
            "專注・\(Words.typeLen(25))"
        )
        XCTAssertEqual(
            WordsPixelBell.tripLabel(tag: "專注", len: 25, flow: 15),
            "專注・\(Words.lenWithFlow(25, flow: 15))"
        )
    }
}
