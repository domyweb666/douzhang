@testable import Douzhang
import XCTest

/// 鈴響頁換成像素介面之後的純算（介面改版 DD4）：上下兩塊怎麼分、這趟收下換到什麼、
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

    // MARK: 上下怎麼分

    func test大手機半頁讓出地面與一段天空() {
        let most = PixelBellMath.sheetMost(room: 763, ground: 312)
        XCTAssertEqual(most, 763 - 312 - Tokens.PixelBell.skyLeast, accuracy: 0.001)
    }

    func test小手機半頁至少拿得到固定的幾成() {
        let most = PixelBellMath.sheetMost(room: 500, ground: 312)
        XCTAssertEqual(most, 500 * Tokens.PixelBell.sheetShare, accuracy: 0.001)
    }

    func test壞掉的高度半頁是零也不會比這一頁高() {
        XCTAssertEqual(PixelBellMath.sheetMost(room: 0, ground: 312), 0)
        XCTAssertEqual(PixelBellMath.sheetMost(room: .nan, ground: 312), 0)
        XCTAssertEqual(PixelBellMath.sheetMost(room: 600, ground: .nan), 0)
        XCTAssertEqual(PixelBellMath.sheetMost(room: 600, ground: -900), 600)
    }

    func test還沒上來只露出跟土層一樣高的一截() {
        let peek = Tokens.PixelBell.peek
        XCTAssertEqual(PixelBellMath.shown(tall: 400, raised: false), peek)
        XCTAssertEqual(PixelBellMath.shown(tall: 400, raised: true), 400)
        // 半頁比那一截還矮：露出整張，不會多出一塊空的
        XCTAssertEqual(PixelBellMath.shown(tall: peek - 10, raised: false), peek - 10)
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
        XCTAssertEqual(WordsPixelBell.stockAfter(150), "收下之後倉庫有 150 份。")
        XCTAssertEqual(
            WordsPixelBell.tripLabel(tag: "專注", len: 25, flow: 0),
            "專注・\(Words.typeLen(25))"
        )
        XCTAssertEqual(
            WordsPixelBell.tripLabel(tag: "專注", len: 25, flow: 15),
            "專注・\(Words.lenWithFlow(25, flow: 15))"
        )
        let goods = TribeRule.goods(TribeRule.god("t2"))
        XCTAssertEqual(
            WordsPixelBell.yieldSpoken(goods: goods, amount: 25),
            "換\(WordsTribe.goodsName(goods)) 25 份"
        )
    }
}
