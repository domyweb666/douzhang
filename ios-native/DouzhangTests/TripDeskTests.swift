@testable import Douzhang
import XCTest

/// 出門畫面那一份（TripDesk）：剛收下那句、點地圖的一格、半頁收不收、換天重算，與休息畫面怎麼分。
/// 小本子只放記憶體，不寫檔。
@MainActor
final class TripDeskTests: XCTestCase {
    private let berry = TripFind(place: .river, number: 1)
    private let seed: UInt32 = 7

    /// 11 月 3 日早上八點一趟 25 分，編號 a1。
    private func record() -> AppState {
        var state = Store.blank()
        var bean = November.bean(3, 8, 0, len: 25)
        bean.id = "a1"
        state.days[Sample.key(3)] = November.day(bean)
        return state
    }

    private var now: Millis {
        Moment.local(2026, 11, 3, 8, 25) + 1000
    }

    /// 家旁邊沒有固定發現的一格：走到這裡，抽到的那一樣才算數。
    private func plainSpot() throws -> LandSpot {
        let map = LandMaker.map(seed)
        return try XCTUnwrap(LandSpot.home.around.first { spot in
            guard let tile = map.tiles[spot] else { return false }
            if case .find = tile.kind {
                return false
            }
            return true
        })
    }

    /// a1 那趟走到 spot、帶回野莓；nil 就是沒有出門。
    private func makeTrips(_ spot: LandSpot?) -> TripBook {
        let trips = TripBook(folder: nil)
        var sheet = TripSheet(land: LandSeed(seed: seed, time: now - Moment.minute * 60))
        if let spot {
            sheet.orders["a1"] = TripOrder(legs: [[spot]], gift: berry)
        }
        trips.take([sheet])
        return trips
    }

    private func makeDesk(_ trips: TripBook) -> TribeDesk {
        let desk = TribeDesk()
        let book = TribeBook(folder: nil, defaults: nil)
        desk.refresh(record(), book: book, trips: trips, now: now)
        return desk
    }

    func test剛收下講帶了什麼回來() throws {
        let desk = try makeDesk(makeTrips(plainSpot()))
        desk.greet(now: now)
        XCTAssertEqual(desk.toast?.text.hasPrefix("他們回來了，帶了野莓"), true)
        desk.closeAll()
    }

    func test那趟沒出門照原本講物資() throws {
        let desk = makeDesk(makeTrips(nil))
        let gain = try XCTUnwrap(desk.snapshot?.lastGain)
        desk.greet(now: now)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gainFull(gain))
        desk.closeAll()
    }

    func test點走過的與過不去的只講一句不改方向() throws {
        let spot = try plainSpot()
        let trips = makeTrips(spot)
        let desk = makeDesk(trips)
        desk.trip.touch(.home, book: trips)
        XCTAssertEqual(desk.trip.note, WordsLand.home)
        desk.trip.touch(LandSpot(x: 40, y: 0), book: trips)
        XCTAssertEqual(desk.trip.note, WordsLand.cloud)
        desk.trip.touch(spot, book: trips)
        XCTAssertEqual(desk.trip.note?.hasPrefix("第 1 趟，野莓。"), true)
        XCTAssertNil(trips.target)
    }

    func test點霧裡的設成目標再點一次取消() throws {
        let trips = try makeTrips(plainSpot())
        let desk = makeDesk(trips)
        let fog = try XCTUnwrap(desk.trips?.edge.first)
        desk.trip.touch(.home, book: trips)
        desk.trip.touch(fog, book: trips)
        XCTAssertEqual(trips.target, fog)
        XCTAssertNil(desk.trip.note)
        desk.trip.touch(fog, book: trips)
        XCTAssertNil(trips.target)
    }

    func test全部收掉時出門的半頁與整張也收() {
        let desk = makeDesk(makeTrips(nil))
        desk.trip.panel = .things
        desk.trip.inWhole = true
        desk.closeAll()
        XCTAssertNil(desk.trip.panel)
        XCTAssertFalse(desk.trip.inWhole)
    }

    func test換了一天要重算() {
        let desk = makeDesk(makeTrips(nil))
        XCTAssertFalse(desk.trip.isStale(now: now))
        XCTAssertTrue(desk.trip.isStale(now: Moment.local(2026, 11, 4, 8)))
    }

    func test紀念物的日期是回答的時刻() {
        let answers = [1: TripAnswer(pick: 0, time: 42), 2: TripAnswer(pick: 1, time: 50)]
        XCTAssertEqual(ThingsPage.time(of: .blade, answers: answers), 42)
        // 第二題拿到第一題剩下的那樣
        XCTAssertEqual(ThingsPage.time(of: .jar, answers: answers), 50)
        XCTAssertNil(ThingsPage.time(of: .feather, answers: answers))
    }

    func test東西怎麼來的() throws {
        let shot = try XCTUnwrap(makeDesk(makeTrips(plainSpot())).trips)
        func origin(_ item: TripItem) -> String? {
            ThingsPage.origin(item, shot, answers: [:])
        }
        XCTAssertNil(origin(.fire))
        XCTAssertEqual(origin(.find(berry))?.hasPrefix("第 1 趟，"), true)
        XCTAssertEqual(origin(.find(berry))?.hasSuffix("從河邊帶回來的"), true)
        XCTAssertEqual(origin(.made(.jam)), "野莓跟營火湊的")
    }

    func test發生過的事把帶回來的與湊出來的照時刻排進去() {
        let events: [TribeEvent] = [.era(.farming, time: 30), .era(.stone, time: 10)]
        let entries = TribeHistory.entries(events, found: [berry: 20], made: [.jam: 25])
        XCTAssertEqual(entries.map(\.time), [30, 25, 20, 10])
        XCTAssertEqual(entries[1].text, "湊出焦掉的果醬")
        XCTAssertEqual(entries[2].text, "從河邊帶回野莓")
        XCTAssertEqual(Set(entries.map(\.id)).count, 4)
    }

    func test休息畫面卡片先讓時間放得下() {
        XCTAssertEqual(HomeRestStack.cardHeight(wanted: 160, room: 600, clock: 90), 160)
        XCTAssertEqual(HomeRestStack.cardHeight(wanted: 900, room: 500, clock: 90), 410)
        XCTAssertEqual(HomeRestStack.cardHeight(wanted: 900, room: 50, clock: 90), 0)
    }

    func test出門的人影留一個顧火最多四個() {
        XCTAssertEqual(HomeTribeDawn.walkers(1), 1)
        XCTAssertEqual(HomeTribeDawn.walkers(3), 2)
        XCTAssertEqual(HomeTribeDawn.walkers(12), 4)
    }
}
