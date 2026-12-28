@testable import Douzhang
import XCTest

/// 小本子上的一棵樹：一次付清、釘、分配、換物資，與總數守恆（LL 規格第 0 節鐵則 1、2）。
@MainActor
final class GroveBookTests: XCTestCase {
    private let now = TreeSample.late
    private let rich = TreeSample.state(
        ["t1": 3000, "t2": 3000, "t3": 3000, "t4": 3000, "t5": 3000, "c1": 3000]
    )

    private func book(_ sheet: TribeSheet = TribeSheet()) -> TribeBook {
        let book = TribeBook(folder: nil, defaults: nil)
        book.adopt(sheet)
        return book
    }

    private func raw(_ book: TribeBook, _ state: AppState) -> [TribeGoods: Int] {
        GroveTally(state, sheet: book.sheet).flow.raw
    }

    /// 紀錄帶回來的減掉地上付的、換物資少掉的。跟怎麼分成六種無關，另外算一次
    private func expected(_ book: TribeBook, _ state: AppState) -> Int {
        let came = Tribe.earned(state, plots: book.plots, tree: book.tree).values.reduce(0, +)
        let paid = book.plots.values.reduce(0) { $0 + $1.paid }
        let lost = book.tree.swaps.values.reduce(0) { $0 + $1.gave - $1.got }
        return came - paid - lost
    }

    private func check(_ book: TribeBook, _ state: AppState, line: UInt = #line) {
        XCTAssertEqual(
            raw(book, state).values.reduce(0, +), expected(book, state), line: line
        )
    }

    // MARK: 總數守恆

    func testEveryDeedKeepsTotal() {
        let book = book()
        var dice = SystemRandomNumberGenerator()
        var spot = 0
        for step in 0 ..< 120 {
            let time = now + Double(step)
            let was = raw(book, rich)
            let item = GroveTable.items.randomElement(using: &dice) ?? GroveTable.items[0]
            switch step % 5 {
            case 0:
                let small = GroveItem(god: item.god, tier: step % 10 == 0 ? 0 : item.tier)
                book.build(small, at: spot % 12, state: rich, now: time)
                spot += 1
                XCTAssertTrue(raw(book, rich).allSatisfy { $0.value <= was[$0.key] ?? 0 })
            case 1:
                book.move(from: step % 12, to: (step * 7) % 12, state: rich, now: time)
                XCTAssertEqual(raw(book, rich), was)
            case 2:
                book.pin([item.text, "", GrovePin.auto][step % 3], now: time)
                XCTAssertEqual(raw(book, rich), was)
            case 3:
                book.swap(from: "stone", to: "wood", got: 10, state: rich, now: time)
            default:
                book.clear(at: step % 12, state: rich, now: time)
            }
            check(book, rich)
        }
    }

    func testTwoPhonesKeepTotal() throws {
        let phone = book()
        let pad = book()
        let first = GroveItem(god: .earth, tier: 1)
        _ = try phone.build(first, at: 0, state: rich, now: now).get()
        _ = try pad.build(first, at: 1, state: rich, now: now + 1).get()
        _ = try pad.build(GroveItem(god: .forge, tier: 1), at: 2, state: rich, now: now + 2).get()
        phone.pin("stars:1", now: now)
        for _ in 0 ..< 3 {
            phone.take([pad.sheet])
            pad.take([phone.sheet])
        }
        XCTAssertEqual(phone.plots, pad.plots)
        XCTAssertEqual(phone.plots.count, 2)
        check(phone, rich)
        XCTAssertEqual(raw(phone, rich), raw(pad, rich))
    }

    // MARK: 點亮拿掉了

    /// 別台、舊備份帶來的節點：一份都不扣，合幾次、匯入幾次都一樣，也換不回東西
    func testNodesNeverPayAgain() {
        let keys = [TreeSample.key("t1", .learn, 1), TreeSample.key("t1", .rite, 0)]
        let old = TribeSheet(tree: TreeSample.log(keys))
        let plain = raw(book(), rich)
        let mine = book()
        for step in 0 ..< 3 {
            mine.take([old])
            mine.hold(old)
            mine.adoptHeld(now: now + Double(step))
            XCTAssertEqual(raw(mine, rich), plain)
        }
        XCTAssertEqual(mine.tree.nodes.count, 2)
    }

    // MARK: 蓋、拆

    func testHousePaysBothAtOnce() throws {
        let poor = TreeSample.state(["t1": 60])
        let farm = GroveItem(god: .earth, tier: 1)
        let mine = book()
        let failed = mine.build(farm, at: 0, state: poor, now: now)
        XCTAssertEqual(failed, .failure(.short(need: 40)))
        XCTAssertTrue(mine.plots.isEmpty)
        let done = try mine.build(farm, at: 0, state: rich, now: now).get()
        XCTAssertTrue(done.finished)
        XCTAssertEqual(mine.plots[0]?.parts, ["grain": 60, "clay": 40])
        XCTAssertEqual(mine.build(farm, at: 1, state: rich, now: now), .failure(.notOffered))
    }

    func testHousesStayAndSmallThingsRefund() throws {
        let mine = book()
        let was = raw(mine, rich)
        _ = try mine.build(GroveItem(god: .stars, tier: 0), at: 0, state: rich, now: now).get()
        _ = try mine.clear(at: 0, state: rich, now: now).get()
        XCTAssertEqual(raw(mine, rich), was)
        _ = try mine.build(GroveItem(god: .stars, tier: 1), at: 0, state: rich, now: now).get()
        XCTAssertEqual(mine.clear(at: 0, state: rich, now: now), .failure(.rooted))
        XCTAssertNotNil(mine.plots[0])
    }

    /// 以前的工地：照它自己記的價錢、只收它自己那一種
    func testOldSiteKeepsItsPrice() throws {
        let site = TribePlot(typeId: "t2", tier: 2, paid: 100, startedAt: now, cost: 270)
        let mine = book(TribeSheet(plots: [4: site], marks: [4: now]))
        let was = raw(mine, rich)
        let done = try mine.give(at: 4, state: rich, now: now + 1).get()
        XCTAssertTrue(done.finished)
        XCTAssertEqual(done.moved, 170)
        XCTAssertEqual(raw(mine, rich)[.stone], (was[.stone] ?? 0) - 170)
        XCTAssertEqual(raw(mine, rich)[.clay], was[.clay])
        check(mine, rich)
    }

    /// 工地沒物資時叫人去釘：五條線每一排的都釘得住，而且包先帶的就是它收的那一種
    func testOldSiteCanBePinnedAndLoadsItsGoods() {
        let poor = TreeSample.state(["t1": 1])
        for (typeId, god) in TribeRule.presetGods {
            for tier in 1 ... TribeRule.tiers {
                let site = TribePlot(typeId: typeId, tier: tier, paid: 50, startedAt: now)
                let mine = book(TribeSheet(plots: [4: site], marks: [4: now]))
                let item = GroveItem(god: god, tier: tier)
                XCTAssertTrue(mine.pin(item.text, now: now + 1), item.text)
                let shot = mine.shot(poor, now: now + 1)
                XCTAssertEqual(shot.grove.next.item, item)
                XCTAssertEqual(Grove.plan(shot).map(\.goods), [TribeRule.goods(god)], item.text)
            }
        }
    }

    /// 自訂標籤的、小東西的舊工地不在樹上：釘不了，樹頁也沒有它
    func testOldSiteOffTreeCannotBePinned() {
        for (typeId, tier) in [(TreeSample.custom, 2), ("t2", 0)] {
            let site = TribePlot(typeId: typeId, tier: tier, paid: 20, startedAt: now)
            let mine = book(TribeSheet(plots: [4: site], marks: [4: now]))
            XCTAssertNil(GroveItem(plot: site))
            XCTAssertFalse(mine.shot(rich, now: now).grove.cells.contains { $0.state == .site })
        }
    }

    // MARK: 分配

    func testCarryIsWrittenOnceAndKeepsTotal() throws {
        let state = TreeSample.state(["t2": 50])
        let last = try XCTUnwrap(Tribe.sortedBeans(state).last)
        let mine = book()
        let total = raw(mine, state).values.reduce(0, +)
        mine.carry(tripKey: "沒有這一趟", state: state)
        XCTAssertTrue(mine.loads.isEmpty)
        mine.carry(tripKey: Tribe.key(of: last), state: state)
        let wrote = mine.loads
        XCTAssertEqual(wrote.count, 1)
        mine.pin("", now: now)
        mine.carry(tripKey: Tribe.key(of: last), state: state)
        XCTAssertEqual(mine.loads, wrote)
        XCTAssertEqual(raw(mine, state).values.reduce(0, +), total)
    }

    func testPinOnlyOpenItems() {
        let mine = book()
        XCTAssertFalse(mine.pin("earth:2", now: now))
        XCTAssertFalse(mine.pin("earth:0", now: now))
        XCTAssertNil(mine.pinned)
        XCTAssertTrue(mine.pin("earth:1", now: now))
        XCTAssertEqual(mine.shot(rich, now: now).grove.next.how, .own)
    }

    // MARK: 換時代

    /// 樹開的排看得到；現在的地塊配舊時代算，前後還是不一樣高
    func testShownRowsKeepEraStep() {
        let plots = [TribePlotState](repeating: .empty, count: TribeRule.plotCount)
        let farming = TribeLand.shownRows(era: .farming, plots: plots, tree: 2)
        XCTAssertLessThan(farming, TribeLand.shownRows(era: .bronze, plots: plots, tree: 2))
        XCTAssertEqual(TribeLand.shownRows(era: .stone, plots: plots, tree: 6), 6)
    }
}
