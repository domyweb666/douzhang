@testable import Douzhang
import XCTest

/// 升級進來的人：房子降價多付的回到餘額、地圖的建築與花費全退、以前搬回來的留著
/// （規格第 3、4.2 節，7.3）。後面幾條順便走小本子存檔、匯入、清除（7.2 第 5、6 條）。
@MainActor
final class TreeMoveInTests: XCTestCase {
    private let suite = "TreeMoveInTests-" + UUID().uuidString
    private let now = TribeSample.now

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: nil)
    }

    /// 舊價錢（100／900／2400／4800／9600）存下來的一塊：沒有 cost 欄。
    private func old(_ typeId: String, _ tier: Int, _ paid: Int, done: Bool = true) -> TribePlot {
        let doneAt: Millis? = done ? 2000 : nil
        return TribePlot(typeId: typeId, tier: tier, paid: paid, startedAt: 1000, doneAt: doneAt)
    }

    /// 鍛造五棟都蓋好；智慧第三棟付了 500 的工地；星辰第三棟付了 700 的工地；一個小東西。
    private var oldPlots: [Int: TribePlot] {
        [
            0: old("t2", 1, 100), 1: old("t2", 2, 900), 2: old("t2", 3, 2400),
            3: old("t2", 4, 4800), 4: old("t2", 5, 9600),
            5: old("t3", 1, 100), 6: old("t3", 2, 900), 7: old("t3", 3, 500, done: false),
            8: old("t4", 1, 100), 9: old("t4", 2, 900), 10: old("t4", 3, 700, done: false),
            11: old("t1", 0, 50),
        ]
    }

    // MARK: 7.3-1、7.3-2

    func test降價那張表每一列多付的回到餘額() {
        let cleaned = TribeLand.clean(oldPlots)
        let paid = [100, 300, 600, 900, 1200, 100, 300, 500, 100, 300, 600, 50]
        XCTAssertEqual((0 ..< 12).map { cleaned[$0]?.paid ?? -1 }, paid)
        // 蓋好的還是蓋好；500 的還在蓋；700 的直接蓋好，時刻補動工那一刻
        XCTAssertEqual(cleaned[2]?.doneAt, 2000)
        XCTAssertNil(cleaned[7]?.doneAt)
        XCTAssertEqual(cleaned[10]?.doneAt, 1000)
        // 舊地塊不補價錢那一欄
        XCTAssertTrue(cleaned.values.allSatisfy { $0.cost == nil })
        // 當初剛好付完的人：鍛造回 600＋1800＋3900＋8400，智慧回 600，星辰回 600＋100
        let amounts = ["t1": 50, "t2": 17800, "t3": 1500, "t4": 1700]
        let shot = Tribe.snapshot(TreeSample.state(amounts), plots: cleaned, now: now)
        let balances = shot.stocks.prefix(4).map(\.balance)
        XCTAssertEqual(balances, [0, 14700, 600, 700])
        XCTAssertEqual(TribeSample.built(shot.plots[7])?.cost, 600)
        XCTAssertEqual(TribeSample.built(shot.plots[7])?.isDone, false)
        // 前面的蓋法視為學會，樹上是蓋好的
        XCTAssertEqual(shot.tree.cell(TreeSample.node("t2", .learn, 4))?.state, .built)
        XCTAssertEqual(shot.tree.cell(TreeSample.node("t3", .learn, 2))?.state, .site)
    }

    func test同一份舊檔清兩次一樣兩台各自清再合併也一樣不蓋新的時刻() {
        let cleaned = TribeLand.clean(oldPlots)
        XCTAssertEqual(TribeLand.clean(cleaned), cleaned)
        let phone = TribeJoin.merged(TribeSheet(plots: oldPlots), [])
        let tablet = TribeJoin.merged(TribeSheet(plots: oldPlots), [])
        XCTAssertEqual(phone.plots, cleaned)
        XCTAssertEqual(TribeJoin.merged(phone, [tablet]), phone)
        XCTAssertEqual(TribeJoin.merged(TribeSheet(plots: oldPlots), [phone]), phone)
        // 時刻照舊檔的：蓋好那一刻，工地是動工那一刻
        XCTAssertEqual(phone.marks[2], 2000)
        XCTAssertEqual(phone.marks[10], 1000)
    }

    // MARK: 7.3-3、7.3-4

    func test地圖的建築被丟掉付的回到各自的標籤那塊地的時刻留著() {
        let cart = CraftKind.cart
        var sheet = TribeSheet(marks: [0: 5000, 20: 6000])
        sheet.plots[0] = TribeSample.plot("t1", tier: 1)
        sheet.plots[20] = TribePlot(
            typeId: cart.typeId,
            tier: TribeLand.craftTier,
            paid: cart.cost,
            startedAt: 1000,
            doneAt: 6000,
            parts: ["t1": cart.cost - 20, "t2": 20]
        )
        XCTAssertNil(TribeLand.cost(cart.typeId, tier: TribeLand.craftTier))
        let settled = TribeJoin.settled(sheet)
        XCTAssertEqual(settled.plots.keys.sorted(), [0])
        XCTAssertEqual(settled.marks, [0: 5000, 20: 6000])
        XCTAssertEqual(TribeLand.spent(settled.plots), ["t1": 100])
        let state = TreeSample.state(["t1": 300, "t2": 50])
        let stocks = TribeLand.stocks(state, plots: settled.plots)
        XCTAssertEqual(stocks.prefix(2).map(\.balance), [200, 50])
    }

    private func outing() -> TripTrail {
        var trail = TripTrail()
        trail.sheet.land = LandSeed(seed: 7, time: TripTrail.begin)
        // 一趟 25 分鐘、搬回 5 份；再花 1 份買乾糧
        trail.keep(25, "0,-1|||5|")
        trail.buy(.food(0))
        return trail
    }

    func test買據點招待乾糧的不扣以前搬回來的還在() {
        var trail = outing()
        let mapped = TribeLand.stocks(trail.state, plots: [:], trip: trail.shot).first
        XCTAssertEqual(mapped?.balance, 25 + 5 - 1)
        let hauled = Trip.hauled(trail.state, sheet: trail.sheet, plots: [:])
        XCTAssertEqual(hauled, ["t1": 5])
        let plain = TribeLand.stocks(trail.state, plots: [:], hauled: hauled).first
        XCTAssertEqual(plain?.balance, 30)
        // 每一趟搬得動幾份是出門那一刻寫下的：地圖的建築在不在，這個數字都不變
        trail.raise([.cart])
        XCTAssertEqual(Trip.hauled(trail.state, sheet: trail.sheet, plots: trail.plots), hauled)
        XCTAssertTrue(Trip.hauled(trail.state, sheet: TripSheet(), plots: [:]).isEmpty)
    }

    func test掛著的那條路算出來的餘額不扣買的小本子驗的跟畫面同一個數() throws {
        let trail = outing()
        let trips = TripBook(folder: nil)
        trips.take([trail.sheet])
        let book = TribeBook(folder: nil, defaults: nil)
        let desk = TribeDesk(mapped: false)
        desk.refresh(trail.state, book: book, trips: trips, now: trail.now)
        XCTAssertNil(desk.trips)
        XCTAssertEqual(desk.snapshot?.stocks.first?.balance, 30)
        XCTAssertEqual(desk.snapshot?.craftOffers.isEmpty, true)
        XCTAssertEqual(book.hauled, ["t1": 5])
        XCTAssertEqual(book.shot(trail.state, now: trail.now).stocks.first?.balance, 30)
        // 30 份全送進第一棟：小本子自己驗的餘額含搬回來的 5 份
        let offer = TribeSample.offer("t1", tier: 1)
        let begun = try book.start(offer, at: 0, state: trail.state, now: trail.now).get()
        XCTAssertEqual(begun.moved, 30)
    }

    // MARK: 7.3-5、7.2-5、7.2-6

    func test一份舊版的完整存檔讀進來房子都在餘額不是負的還能照樣玩() throws {
        let cart = CraftKind.cart
        let text = """
        {"v":2,"plots":{
        "0":{"typeId":"t2","tier":1,"paid":100,"startedAt":1000,"doneAt":2000},
        "1":{"typeId":"t2","tier":2,"paid":900,"startedAt":1000,"doneAt":2000},
        "2":{"typeId":"t2","tier":3,"paid":2400,"startedAt":1000,"doneAt":2000},
        "20":{"typeId":"\(cart.typeId)","tier":1,"paid":\(cart.cost),"startedAt":1000,
        "doneAt":3000,"parts":{"t2":\(cart.cost)}}},
        "marks":{"0":2000,"1":2000,"2":2000,"20":3000},
        "seenCards":["chatter"],"seenOracleWeek":"2026-11-09"}
        """
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: folder.appendingPathComponent(TribeBook.fileName))
        let loaded = book()
        XCTAssertEqual((0 ..< 3).map { loaded.plots[$0]?.paid ?? -1 }, [100, 300, 600])
        XCTAssertEqual(loaded.plots.count, 3)
        XCTAssertEqual(loaded.marks[20], 3000)
        XCTAssertTrue(loaded.tree.isEmpty)
        XCTAssertTrue(loaded.hasSeenCard(.chatter))
        // 當初付了 3400＋建築：現在只算 1000，其他都回來
        let state = TreeSample.state(["t2": 3400 + cart.cost])
        let stock = try XCTUnwrap(loaded.shot(state, now: now).stocks.first { $0.id == "t2" })
        XCTAssertEqual(stock.balance, 2400 + cart.cost)
        // 第四棟的蓋法可以學，點了存成新版，再讀回來還在
        let key = TreeSample.key("t2", .learn, 3)
        XCTAssertEqual(try loaded.light(key, state: state, now: now).get().paid, ["t2": 120])
        XCTAssertEqual(book().tree, loaded.tree)
        XCTAssertEqual(book().tree.nodes.keys.sorted(), ["learn:3:t2"])
        let data = try Data(contentsOf: folder.appendingPathComponent(TribeBook.fileName))
        XCTAssertEqual(try JSONDecoder().decode(TribeSaved.self, from: data).version, 3)
    }

    func test匯入舊備份現有的節點留著沒蓋東西也上傳清除之後全空() {
        let first = book()
        let lit = TreeSample.log([TreeSample.key("t2", .tech, 0)], time: 5000)
        first.adopt(TribeSheet(tree: lit))
        // 沒蓋東西但點過節點：要傳到 iCloud 的那一份不是空的
        XCTAssertEqual(first.cloudSheet?.isEmpty, false)
        // 匯入只有地塊的舊備份：地塊換掉，節點留著
        first.hold(TribeSheet(plots: [3: TribeSample.plot("t2", tier: 1)]))
        first.adoptHeld(now: 9000)
        XCTAssertEqual(first.plots.keys.sorted(), [3])
        XCTAssertEqual(first.tree, lit)
        // 備份裡同一顆比較早、另外多一顆：合起來，早的贏；檔裡沒有地塊就不動地塊
        let keys = [TreeSample.key("t2", .tech, 0), TreeSample.key("t2", .rite, 0)]
        first.hold(TribeSheet(tree: TreeSample.log(keys, time: 4000)))
        first.adoptHeld(now: 9500)
        XCTAssertEqual(first.tree.nodes.keys.sorted(), ["rite:0:t2", "tech:0:t2"])
        XCTAssertEqual(first.tree.nodes["tech:0:t2"]?.time, 4000)
        XCTAssertEqual(first.plots.keys.sorted(), [3])
        XCTAssertEqual(book().tree, first.tree)
        first.reset()
        XCTAssertTrue(first.sheet.isEmpty)
        XCTAssertTrue(first.hauled.isEmpty)
        XCTAssertTrue(book().sheet.isEmpty)
    }

    func test搬家兩塊地都蓋時刻換物資也存起來() throws {
        let state = TreeSample.state(["t1": 200])
        let first = book()
        _ = try first.start(TribeSample.offer("t1", tier: 1), at: 0, state: state, now: now).get()
        let moved = try first.move(from: 0, to: 5, state: state, now: now + 10).get()
        XCTAssertEqual(moved.deed, .moved)
        XCTAssertEqual(first.marks[0], now + 10)
        XCTAssertEqual(first.marks[5], now + 10)
        XCTAssertNil(first.plots[0])
        XCTAssertEqual(book().plots.keys.sorted(), [5])
        // 還沒學會以物易物：換不了，什麼都不存
        let none = first.swap(from: "t1", to: "t2", got: 10, state: state, now: now)
        XCTAssertEqual(none, .failure(.notOpen))
        var learned = first.sheet
        learned.tree.nodes[TreeSample.key("t1", .tech, 4).text] = TreeBuy(parts: [:], time: now)
        first.adopt(learned)
        let done = try first.swap(from: "t1", to: "t2", got: 10, state: state, now: now).get()
        XCTAssertEqual(done.paid, ["t1": 20])
        XCTAssertEqual(book().tree.swaps.count, 1)
        XCTAssertEqual(first.shot(state, now: now).stocks.prefix(2).map(\.balance), [80, 10])
    }
}
