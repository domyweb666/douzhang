@testable import Douzhang
import XCTest

/// 部落畫面共用的那一份（TribeDesk）：點地、動工、送物資、拆掉之後那句話、拜的訊號、震不震、
/// 剛收下那顆講不講。小本子只放記憶體，不寫檔。
@MainActor
final class TribeDeskTests: XCTestCase {
    private let now = Moment.local(2026, 11, 18, 12)
    private let axe = WordsTribe.thingName(.forge, tier: 1)
    private let pile = WordsTribe.thingName(.forge, tier: 0)

    /// 11 月 3 日早上八點一顆「工作」（換到石頭），這麼多分鐘。
    private func worked(_ minutes: Double) -> AppState {
        var record = Store.blank()
        record.days[Sample.key(3)] = November.day(
            SackSample.quiet(November.bean(3, 8, 0, len: minutes, typeId: "t2"))
        )
        return record
    }

    /// 再加一顆「學習」（換到木材）40 分：夠蓋鍛造那條線的第一棟
    private func stocked(_ minutes: Double) -> AppState {
        var record = worked(minutes)
        record.days[Sample.key(4)] = November.day(
            SackSample.quiet(November.bean(4, 8, 0, len: 40, typeId: "t4"))
        )
        return record
    }

    private func makeBook() -> TribeBook {
        TribeBook(folder: nil, defaults: nil)
    }

    private func makeDesk(_ record: AppState, book: TribeBook) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(record, book: book, now: now)
        return desk
    }

    private func offer(_ desk: TribeDesk, tier: Int) throws -> TribeOffer {
        let offers = desk.snapshot?.offers ?? []
        return try XCTUnwrap(offers.first { $0.god == .forge && $0.tier == tier })
    }

    private func balance(_ desk: TribeDesk) -> Int? {
        desk.snapshot?.stock("t2")?.balance
    }

    func test沒有火點地只出那句話() {
        let desk = makeDesk(Store.blank(), book: makeBook())
        desk.tap(0)
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.needFire)
    }

    func test點沒開的排那句話帶還差多久() {
        let desk = makeDesk(worked(60), book: makeBook())
        // 專注了 1 小時，離農耕時代（20 小時）還差 19 小時；第三排（12 起）還沒開
        desk.tap(12)
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.rowLocked(.farming, hours: 19))
        XCTAssertEqual(desk.toast?.text.contains(Words.duration(19 * 60)), true)
        desk.tap(0)
        XCTAssertEqual(desk.picked, 0)
        // 不在地上的編號不理
        desk.tap(99)
        XCTAssertEqual(desk.picked, 0)
    }

    func test小東西蓋好全體拜震一下半頁收掉() throws {
        let record = worked(60)
        let book = makeBook()
        let desk = makeDesk(record, book: book)
        desk.tap(0)
        try desk.start(offer(desk, tier: 0), state: record, book: book, now: now)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: true, seq: 1))
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, "\(pile)蓋好了")
        XCTAssertEqual(balance(desk), 10)
    }

    func test只送一部分最近的拜不震() {
        let record = worked(60)
        let book = makeBook()
        // 以前的工地：要 100，送過 10
        book.adopt(TribeSheet(plots: [0: TribeSample.plot("t2", tier: 1, paid: 10)]))
        let desk = makeDesk(record, book: book)
        desk.tap(0)
        desk.give(state: record, book: book, now: now)
        XCTAssertEqual(desk.finished, 0)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: false, seq: 1))
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, "送了 60 份，\(axe)又高了一點")
        // 手上沒有了再送：什麼都不變，半頁留著
        desk.tap(0)
        desk.give(state: record, book: book, now: now)
        XCTAssertEqual(desk.worship?.seq, 1)
        XCTAssertEqual(desk.picked, 0)
        // 又專注了 10 分：送 10 份過去，還沒蓋好
        let more = worked(70)
        desk.refresh(more, book: book, now: now)
        desk.give(state: more, book: book, now: now)
        XCTAssertEqual(desk.finished, 0)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: false, seq: 2))
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, "送了 10 份，\(axe)又高了一點")
    }

    func test拆掉不拜那種物資跳一下() throws {
        let record = worked(60)
        let book = makeBook()
        let desk = makeDesk(record, book: book)
        desk.tap(0)
        try desk.start(offer(desk, tier: 0), state: record, book: book, now: now)
        let before = desk.worship
        desk.tap(0)
        desk.clear(state: record, book: book, now: now)
        XCTAssertEqual(desk.worship, before)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.bump, TribeBump(goods: "stone", seq: 1))
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.toast?.text, "50 份\(WordsTribe.goodsName(.stone))退回倉庫")
        XCTAssertEqual(balance(desk), 60)
        // 再蓋再拆：跳一下的訊號是新的
        desk.tap(0)
        try desk.start(offer(desk, tier: 0), state: record, book: book, now: now)
        desk.tap(0)
        desk.clear(state: record, book: book, now: now)
        XCTAssertEqual(desk.bump, TribeBump(goods: "stone", seq: 2))
    }

    func test剛收下的那顆三秒內講一次() throws {
        let record = worked(60)
        let kept = SackSample.quiet(November.bean(3, 8, 0, len: 60, typeId: "t2")).keptAt
        let desk = TribeDesk()
        desk.refresh(record, book: makeBook(), now: kept + 1000)
        desk.greet(now: kept + 1000)
        let first = try XCTUnwrap(desk.toast)
        XCTAssertTrue(first.text.contains("+60"))
        XCTAssertNotNil(desk.bump)
        // 收下番茄不拜
        XCTAssertNil(desk.worship)
        desk.greet(now: kept + 2000)
        XCTAssertEqual(desk.toast, first)
    }

    func test超過三秒不講() {
        let record = worked(60)
        let kept = SackSample.quiet(November.bean(3, 8, 0, len: 60, typeId: "t2")).keptAt
        let desk = TribeDesk()
        desk.refresh(record, book: makeBook(), now: kept + 5000)
        desk.greet(now: kept + 5000)
        XCTAssertNil(desk.toast)
        XCTAssertNil(desk.bump)
    }

    func test全部收掉() {
        let desk = makeDesk(worked(60), book: makeBook())
        desk.tap(12)
        desk.tap(0)
        desk.closeAll()
        XCTAssertNil(desk.picked)
        XCTAssertNil(desk.toast)
    }

    func test點到精怪記下是哪一隻全部收掉時清掉() {
        let desk = makeDesk(worked(60), book: makeBook())
        XCTAssertNil(desk.met)
        desk.meet(.chatter)
        XCTAssertEqual(desk.met, .chatter)
        desk.meet(.knocker)
        XCTAssertEqual(desk.met, .knocker)
        desk.closeAll()
        XCTAssertNil(desk.met)
    }

    func test哪幾顆番茄蓋的直接問規則層() throws {
        let record = worked(60)
        let book = makeBook()
        let desk = makeDesk(record, book: book)
        // 空地：沒有來源
        XCTAssertTrue(desk.sources(at: 0, state: record, book: book).isEmpty)
        desk.tap(0)
        try desk.start(offer(desk, tier: 0), state: record, book: book, now: now)
        let found = desk.sources(at: 0, state: record, book: book)
        XCTAssertEqual(found, TribeLand.sources(record, plots: book.plots, at: 0))
        // 一顆 60 分的番茄蓋了 50 份的小東西
        XCTAssertEqual(found.map(\.amount), [TribeRule.smallCost])
        XCTAssertTrue(desk.sources(at: 1, state: record, book: book).isEmpty)
    }

    func test計時中的天色分階往下取頭尾不變() {
        let steps = Tokens.TribePage.dawnSteps
        XCTAssertEqual(HomeTribeDawn.stepped(0), 0)
        XCTAssertEqual(HomeTribeDawn.stepped(1), 1)
        XCTAssertEqual(HomeTribeDawn.stepped(0.5 / steps), 0)
        XCTAssertEqual(HomeTribeDawn.stepped(1.5 / steps), 1 / steps, accuracy: 1e-9)
        // 超出範圍夾住；算不出來當作到點
        XCTAssertEqual(HomeTribeDawn.stepped(-1), 0)
        XCTAssertEqual(HomeTribeDawn.stepped(2), 1)
        XCTAssertEqual(HomeTribeDawn.stepped(.nan), 1)
    }

    func test物資列只列拿過的選著的排第一個一排三個() {
        let stocks = (1 ... 8).map { index in
            TribeStock(
                id: "t\(index)",
                god: .nameless,
                goods: .clay,
                tagName: "標籤\(index)",
                color: .red,
                earned: index == 2 ? 0 : 30,
                spent: 0,
                balance: index == 2 ? 0 : 30
            )
        }
        let rows = TribeStockRow.rows(stocks, first: "t4")
        XCTAssertEqual(rows.map { $0.map(\.id) }, [["t4", "t1", "t3"], ["t5", "t6", "t7"]])
        let big = TribeStockRow.rows(stocks, first: "t4", perRow: 2)
        XCTAssertTrue(big.allSatisfy { $0.count <= 2 })
        XCTAssertEqual(big.flatMap(\.self), rows.flatMap(\.self))
        XCTAssertTrue(TribeStockRow.rows(Array(stocks[1 ... 1]), first: "t1").isEmpty)
    }
}

/// 科技樹接上部落的那幾件事：從半頁去樹上看、選地模式、搬家。
extension TribeDeskTests {
    private var firstHouse: GroveItem {
        GroveItem(god: .forge, tier: 1)
    }

    func test從半頁去樹上看要等半頁收好才開樹頁() {
        let desk = makeDesk(worked(60), book: makeBook())
        desk.tap(0)
        desk.seeTree(firstHouse)
        XCTAssertNil(desk.picked)
        XCTAssertFalse(desk.tree.isOpen)
        desk.sheetClosed()
        XCTAssertTrue(desk.tree.isOpen)
        XCTAssertEqual(desk.treeItem, firstHouse)
        // 沒有排著要看的：半頁自己滑掉不會開樹頁
        desk.tree.isOpen = false
        desk.sheetClosed()
        XCTAssertFalse(desk.tree.isOpen)
    }

    func test選地模式點空地就蓋好點到有東西的地不做事() {
        let record = stocked(60)
        let book = makeBook()
        let desk = makeDesk(record, book: book)
        XCTAssertNil(desk.placingLine)
        desk.pick(firstHouse)
        XCTAssertEqual(desk.placingLine, WordsTribeUI.plantBar(axe))
        desk.place(at: 0, state: record, book: book, trips: nil, now: now)
        XCTAssertNil(desk.planting)
        XCTAssertEqual(desk.toast?.text, "\(axe)蓋好了")
        // 那塊地有東西了：再點它不做事，選地模式留著
        desk.pick(firstHouse)
        desk.place(at: 0, state: record, book: book, trips: nil, now: now)
        XCTAssertEqual(desk.planting, firstHouse)
        desk.stopPlacing()
        XCTAssertFalse(desk.placing)
    }

    func test從樹頁選了要蓋的樹頁先收再開樹頁選地就收() {
        let desk = makeDesk(stocked(60), book: makeBook())
        desk.openTree(at: firstHouse)
        XCTAssertTrue(desk.tree.isOpen)
        desk.pick(firstHouse)
        XCTAssertFalse(desk.tree.isOpen)
        XCTAssertTrue(desk.placing)
        desk.openTree()
        XCTAssertFalse(desk.placing)
        XCTAssertNil(desk.treeItem)
    }

    func test蓋好的房子搬到別塊空地只講一句() throws {
        let record = stocked(120)
        let book = makeBook()
        let desk = makeDesk(record, book: book)
        desk.tap(0)
        try desk.start(offer(desk, tier: 1), state: record, book: book, now: now)
        let left = balance(desk)
        desk.tap(0)
        desk.beginMove(from: 0)
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.tree.moving, 0)
        XCTAssertEqual(desk.placingLine, WordsTribeUI.moveBar(axe))
        desk.place(at: 1, state: record, book: book, trips: nil, now: now)
        XCTAssertNil(desk.tree.moving)
        XCTAssertEqual(desk.toast?.text, "\(axe)搬過去了")
        XCTAssertEqual(desk.snapshot?.plots[0], .empty)
        // 搬家不花物資
        XCTAssertEqual(balance(desk), left)
    }

    func test全部收掉連選地模式與排著要看的那一顆() {
        let desk = makeDesk(worked(60), book: makeBook())
        desk.pick(firstHouse)
        desk.seeTree(firstHouse)
        desk.closeAll()
        XCTAssertFalse(desk.placing)
        desk.sheetClosed()
        XCTAssertFalse(desk.tree.isOpen)
    }
}
