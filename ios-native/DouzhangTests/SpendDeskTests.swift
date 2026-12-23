@testable import Douzhang
import XCTest

/// 花物資：買完兩份快照都換新、只震一次、不會拿舊的餘額超花；清單的先後；點地圖的據點與亮格。
/// 小本子只放記憶體，不寫檔。
@MainActor
final class SpendDeskTests: XCTestCase {
    private let seed: UInt32 = 7
    /// 種子 7 的地圖：家北邊那格是腳印、這格是平地
    private let north = LandSpot(x: 0, y: -1)
    private let flat = LandSpot(x: 2, y: -3)
    private let nest = TripFind(place: .forest, number: 5)
    private let now = Moment.local(2026, 11, 5, 12)

    /// 三日 t2 專注 200 分，編號 a1；四日 t1 專注 60 分，沒有出門
    private func record() -> AppState {
        var state = Store.blank()
        var bean = November.bean(3, 8, 0, len: 200, typeId: "t2")
        bean.id = "a1"
        state.days[Sample.key(3)] = November.day(bean)
        state.days[Sample.key(4)] = November.day(November.bean(4, 8, 0, len: 60))
        return state
    }

    private func makeSheet(_ spot: LandSpot, gift: TripFind? = nil) -> TripSheet {
        var sheet = TripSheet(land: LandSeed(seed: seed, time: Moment.local(2026, 11, 1, 0)))
        sheet.orders["a1"] = TripOrder(legs: [[spot]], gift: gift)
        return sheet
    }

    private func makeTrips(_ sheet: TripSheet) -> TripBook {
        let trips = TripBook(folder: nil)
        trips.take([sheet])
        return trips
    }

    private func makeDesk(_ state: AppState, _ book: TribeBook, _ trips: TripBook) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(state, book: book, trips: trips, now: now)
        return desk
    }

    private func total(_ desk: TribeDesk) -> Int {
        SpendSheet.total(desk.snapshot?.stocks ?? [])
    }

    private func balance(_ desk: TribeDesk, _ typeId: String) -> Int? {
        desk.snapshot?.stocks.first { $0.id == typeId }?.balance
    }

    // MARK: 花

    func test改據點之後兩份都換新只震一次() throws {
        let state = record()
        let book = TribeBook(folder: nil, defaults: nil)
        let trips = makeTrips(makeSheet(north))
        let desk = makeDesk(state, book, trips)
        let people = try XCTUnwrap(desk.trips?.people)
        XCTAssertEqual(total(desk), 260)
        desk.trip.panel = .spend(nil)
        let bought = desk.buy(.camp(.home), state: state, book: book, trips: trips, now: now)
        XCTAssertEqual(bought?.parts, ["t2": 75])
        XCTAssertEqual(desk.trips?.camps[.home], 1)
        XCTAssertEqual(desk.trips?.people, people + SpendSheet.folk(to: 1))
        XCTAssertEqual(balance(desk, "t2"), 125)
        XCTAssertEqual(balance(desk, "t1"), 60)
        XCTAssertNil(desk.trip.panel)
        // 出門紀錄變了，畫面的 onChange 看到已經是新的就不再算
        XCTAssertTrue(desk.isCurrent(plots: book.plots, sheet: trips.sheet))
        XCTAssertEqual(desk.finished, 0)
        desk.rejoice(WordsSpend.raised("家裡", to: 1, folk: SpendSheet.folk(to: 1)))
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.worship, PixelWorship(plot: nil, full: true, seq: 1))
        XCTAssertEqual(desk.toast?.text, "家裡的帳篷改成草屋了，多了 1 個人。")
        desk.closeAll()
    }

    func test別台剛花掉的先算進來不會超花() {
        let state = record()
        let book = TribeBook(folder: nil, defaults: nil)
        let trips = makeTrips(makeSheet(north))
        let desk = makeDesk(state, book, trips)
        var other = trips.sheet
        other.buys["camp:0,0:1"] = TripBuy(parts: ["t2": 200], time: now - 1000)
        trips.take([other])
        XCTAssertEqual(total(desk), 260)
        // 只剩 60 份，改成石頭屋要 150 份
        XCTAssertNil(desk.buy(.camp(.home), state: state, book: book, trips: trips, now: now))
        XCTAssertEqual(total(desk), 60)
        XCTAssertEqual(trips.sheet.buys.count, 1)
        XCTAssertEqual(desk.finished, 0)
    }

    func test蓋建築與拆掉之後兩份都換新() {
        let state = record()
        let book = TribeBook(folder: nil, defaults: nil)
        var sheet = makeSheet(north, gift: nest)
        sheet.mixes[MixKind.chick.rawValue] = Moment.local(2026, 11, 3, 12)
        let trips = makeTrips(sheet)
        let desk = makeDesk(state, book, trips)
        XCTAssertEqual(desk.snapshot?.craftOffers.map(\.kind), [.coop])
        desk.tap(0)
        desk.build(.coop, state: state, book: book, trips: trips, now: now)
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.trips?.crafts, [.coop])
        XCTAssertEqual(desk.snapshot?.craftOffers, [])
        XCTAssertEqual(total(desk), 260 - CraftKind.coop.cost)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.toast?.text, "雞舍蓋好了，多了 1 個人。")
        desk.tap(0)
        desk.clear(state: state, book: book, trips: trips, now: now)
        XCTAssertEqual(desk.trips?.crafts, [])
        XCTAssertEqual(total(desk), 260)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.toast?.text, "80 份物資退回倉庫")
        desk.closeAll()
    }

    // MARK: 清單

    func test據點指定的最前面再來便宜的近的() {
        let near = LandSpot(x: 1, y: 0)
        let far = LandSpot(x: 0, y: 4)
        let hut = LandSpot(x: -1, y: 0)
        var shot = TripShotSample.blank()
        shot.camps = [.home: 1, near: 0, far: 0, hut: 1, LandSpot(x: 0, y: 1): 2]
        XCTAssertEqual(SpendSheet.order(shot, first: nil), [near, far, .home, hut])
        XCTAssertEqual(SpendSheet.order(shot, first: hut), [hut, near, far, .home])
    }

    func test多幾個人寫的是這次多的() {
        XCTAssertEqual(SpendSheet.folk(to: 1), 1)
        XCTAssertEqual(SpendSheet.folk(to: 2), 2)
    }

    // MARK: 點地圖

    func test點還能改建的據點記下來只拿得到一次() {
        let trips = makeTrips(makeSheet(flat))
        let desk = makeDesk(record(), TribeBook(folder: nil, defaults: nil), trips)
        XCTAssertEqual(desk.trips?.camps[flat], 0)
        desk.trip.touch(flat, book: trips)
        XCTAssertEqual(desk.trip.camp, flat)
        XCTAssertNil(trips.target)
        // 整頁部落正要打開：留著給它；關掉就清掉
        desk.trip.closeAll(keepsCamp: true)
        XCTAssertEqual(desk.trip.takeCamp(), flat)
        XCTAssertNil(desk.trip.takeCamp())
        desk.trip.touch(flat, book: trips)
        desk.trip.closeAll()
        XCTAssertNil(desk.trip.camp)
        // 沒開成的據點不會留到點下一格
        desk.trip.touch(flat, book: trips)
        desk.trip.touch(LandSpot(x: 40, y: 0), book: trips)
        XCTAssertNil(desk.trip.camp)
        XCTAssertEqual(desk.trip.note, WordsLand.cloud)
    }

    func test點改到最高的據點只講一句() {
        var sheet = makeSheet(flat)
        sheet.buys["camp:2,-3:2"] = TripBuy(parts: ["t2": 150], time: now - 1000)
        let trips = makeTrips(sheet)
        let desk = makeDesk(record(), TribeBook(folder: nil, defaults: nil), trips)
        desk.trip.touch(flat, book: trips)
        XCTAssertNil(desk.trip.camp)
        XCTAssertEqual(desk.trip.note?.hasPrefix("東北邊的石頭屋。"), true)
    }

    func test點亮著的格子設成目標再點一次取消() throws {
        var sheet = makeSheet(north)
        let time = now - 1000
        sheet.buys["guest:0"] = TripBuy(parts: ["t2": 80], time: time, spot: north)
        let trips = makeTrips(sheet)
        let state = record()
        let book = TribeBook(folder: nil, defaults: nil)
        let desk = makeDesk(state, book, trips)
        let guest = try XCTUnwrap(desk.trips?.news[north])
        let idle = try WordsLand.status(XCTUnwrap(desk.trips))
        XCTAssertEqual(idle, "北邊有一格亮著，客人說那裡有東西。")
        desk.trip.touch(north, book: trips)
        XCTAssertEqual(trips.target, north)
        XCTAssertNil(desk.trip.camp)
        desk.refresh(state, book: book, trips: trips, now: now)
        let aimed = try WordsLand.status(XCTUnwrap(desk.trips))
        XCTAssertEqual(aimed, WordsGuest.goal(guest, spot: north))
        XCTAssertEqual(try LandScroll.focus(XCTUnwrap(desk.trips)), north)
        desk.trip.touch(north, book: trips)
        XCTAssertNil(trips.target)
    }

    /// 走到的那格不留著當目標：之後有客人的東西放在那裡，要使用者自己點。
    func test走到了就放掉目標() {
        let trips = makeTrips(TripSheet(land: LandSeed(seed: seed, time: now - 5000)))
        let state = record()
        let book = TribeBook(folder: nil, defaults: nil)
        let desk = makeDesk(state, book, trips)
        desk.trip.touch(north, book: trips)
        desk.refresh(state, book: book, trips: trips, now: now)
        XCTAssertEqual(trips.target, north)
        trips.take([makeSheet(north)])
        desk.refresh(state, book: book, trips: trips, now: now)
        XCTAssertNil(trips.target)
        var sheet = trips.sheet
        sheet.buys["guest:0"] = TripBuy(parts: ["t2": 80], time: now - 1000, spot: north)
        trips.take([sheet])
        desk.refresh(state, book: book, trips: trips, now: now)
        XCTAssertNotNil(desk.trips?.news[north])
        XCTAssertNil(desk.trips?.target)
    }
}
