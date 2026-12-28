@testable import Douzhang
import XCTest

/// 一棵樹的規則（LL 規格 1.3 到 1.6）。隨機的幾局跟 logic.js 對答案在 GroveAnswerTests。
final class GroveRuleTests: XCTestCase {
    private let now = GroveSample.now
    private let rich = Dictionary(uniqueKeysWithValues: TribeGoods.allCases.map { ($0, 9000) })

    /// 照順序放在第 0 塊起。
    private func land(_ items: [String], tree: TreeLog = TreeLog()) -> GroveLand {
        GroveLand(plots: plots(items), tree: tree)
    }

    private func plots(_ items: [String]) -> [Int: TribePlot] {
        let found = items.enumerated().map { ($0.offset, GroveSample.plot($0.element)) }
        return Dictionary(uniqueKeysWithValues: found)
    }

    private func item(_ text: String) throws -> GroveItem {
        try XCTUnwrap(GroveItem(text))
    }

    private func pin(_ text: String) -> GrovePin {
        GrovePin(item: text, time: now)
    }

    // MARK: 價錢與折扣（1.4）

    func test三十樣每排六種物資各兩次都是兩種() {
        XCTAssertEqual(GroveTable.items.count, 30)
        for tier in 1 ... 5 {
            var count: [TribeGoods: Int] = [:]
            for item in GroveTable.items where item.tier == tier {
                XCTAssertEqual(item.base.count, 2)
                for goods in item.base.keys {
                    count[goods, default: 0] += 1
                }
            }
            XCTAssertEqual(count, Dictionary(uniqueKeysWithValues: TribeGoods.allCases.map {
                ($0, 2)
            }))
        }
    }

    func test折扣看物資自己那種加所有的最多三成() throws {
        let well = try item("earth:2")
        XCTAssertEqual(land([]).price(well), [.grain: 240, .wood: 160])
        // 水井：穀子少一成五，木頭不動
        XCTAssertEqual(land(["earth:2"]).price(well), [.grain: 204, .wood: 160])
        let most = ["earth:2", "stars:2", "forge:3", "forge:5", "wisdom:5", "stars:5"]
        // 一成五加兩成夾在三成；一成加兩成剛好三成
        XCTAssertEqual(land(most).price(well), [.grain: 168, .wood: 112])
    }

    func test小東西學到三十塔樓是全部() throws {
        let field = try item("earth:0")
        let jar = try item("nameless:0")
        XCTAssertEqual(land([]).price(field), [.grain: 50])
        XCTAssertEqual(land(["earth:1"]).price(field), [.grain: 30])
        XCTAssertEqual(land(["earth:1"]).price(jar), [.clay: 50])
        XCTAssertEqual(land(["nameless:5"]).price(jar), [.clay: 30])
        XCTAssertEqual(land(["nameless:5"]).price(field), [.grain: 30])
    }

    func test村民與換物資看房子換物資以前學過也算() {
        XCTAssertEqual(land(["strength:2", "strength:3", "strength:5"]).folk, 5)
        XCTAssertNil(land([]).swapRate)
        XCTAssertEqual(land(["earth:5"]).swapRate, 2)
        let learned = TreeSample.log([TreeSample.key("t1", .tech, 4)])
        XCTAssertEqual(land([], tree: learned).swapRate, 2)
        XCTAssertNil(land([], tree: TreeSample.log([TreeSample.key("t2", .tech, 4)])).swapRate)
    }

    // MARK: 開排、開地（1.5）

    func test蓋好三樣開下一排以前蓋過學過的也開著() {
        XCTAssertEqual(land(["earth:1", "forge:1"]).openRows, 1)
        XCTAssertEqual(land(["earth:1", "forge:1", "stars:1"]).openRows, 2)
        let learned = TreeSample.log([TreeSample.key("t4", .learn, 3)])
        XCTAssertEqual(land([], tree: learned).openRows, 4)
        // 自訂標籤的舊房子不算三十樣，那一排照樣開著
        let old = GroveLand(plots: [0: TribeSample.plot("c1", tier: 3)], tree: TreeLog())
        XCTAssertEqual(old.openRows, 3)
        XCTAssertTrue(old.built.isEmpty)
    }

    func test地開幾排是時代與樹多一排取大的() {
        XCTAssertEqual(land([]).landRows(.stone), 2)
        XCTAssertEqual(land(["earth:1", "forge:1", "stars:1"]).landRows(.stone), 3)
        XCTAssertEqual(land([]).landRows(.city), 6)
        let learned = TreeSample.log([TreeSample.key("t4", .learn, 4)])
        XCTAssertEqual(land([], tree: learned).landRows(.stone), 6)
    }

    func test舊工地照自己的價錢只收自己那一種() throws {
        var site = TribeSample.plot("t1", tier: 2)
        site.paid = 100
        site.cost = 270
        site.doneAt = nil
        let land = GroveLand(plots: [3: site], tree: TreeLog())
        let well = try item("earth:2")
        XCTAssertEqual(land.need(well), [.grain: 170])
        let shot = Grove.shot(land: land, raw: [.grain: 60], pin: pin("earth:2"))
        XCTAssertEqual(shot.next.how, .own)
        XCTAssertEqual(shot.next.lack, [.grain: 110])
        XCTAssertEqual(shot.cells.first { $0.item == well }?.state, .site)
    }

    // MARK: 下一樣（1.3）

    func test四種狀態() throws {
        let empty = land([])
        let auto = Grove.shot(land: empty, raw: [.stone: 60, .wood: 10], pin: nil)
        XCTAssertEqual(auto.next.item, try item("forge:1"))
        XCTAssertEqual(auto.next.how, .auto)
        XCTAssertEqual(auto.next.lack, [.wood: 30])
        XCTAssertEqual(Grove.shot(land: empty, raw: rich, pin: pin(GrovePin.auto)).next.how, .auto)
        let own = Grove.shot(land: empty, raw: [:], pin: pin("stars:1"))
        XCTAssertEqual(own.next.how, .own)
        XCTAssertEqual(own.next.need, [.wood: 60, .pigment: 40])
        let off = Grove.shot(land: empty, raw: [:], pin: pin(""))
        XCTAssertEqual(off.next, GroveNext(item: nil, how: .off))
        let all = land(GroveTable.items.map(\.text))
        XCTAssertEqual(Grove.shot(land: all, raw: [:], pin: pin("")).next.how, .done)
    }

    func test釘的蓋好了還沒開都回到村民挑() {
        XCTAssertEqual(Grove.shot(land: land([]), raw: rich, pin: pin("earth:2")).next.how, .auto)
        let shot = Grove.shot(land: land(["earth:1"]), raw: rich, pin: pin("earth:1"))
        XCTAssertEqual(shot.next.how, .auto)
        XCTAssertEqual(shot.next.item?.text, "forge:1")
        XCTAssertEqual(shot.ready, 5)
    }

    func test差幾份用真的負數() {
        let shot = Grove.shot(land: land([]), raw: [.grain: -20], pin: pin("earth:1"))
        XCTAssertEqual(shot.next.lack, [.grain: 80, .clay: 40])
    }

    // MARK: 祭典（1.6）

    func test祭典畫面照順序給還沒有的給完就沒有() {
        XCTAssertEqual(Grove.gifts(stars: 2, owned: [.flowers, .cheer]), [.rain, .smoke])
        XCTAssertEqual(Grove.gifts(stars: 99, owned: []).count, TreeShow.allCases.count)
        XCTAssertTrue(Grove.gifts(stars: 0, owned: []).isEmpty)
    }
}
