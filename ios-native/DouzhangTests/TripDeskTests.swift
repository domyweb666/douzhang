@testable import Douzhang
import XCTest

/// 出門探險畫面那一份（TripDesk）與版面的算法：剛收下那句、擺滿了沒、半頁收不收、
/// 擺了東西地平線讓多少、休息畫面怎麼分。小本子只放記憶體，不寫檔。
@MainActor
final class TripDeskTests: XCTestCase {
    private let berry = TripFind(place: .river, number: 1)

    /// 11 月 3 日早上八點一顆 25 分，編號 a1。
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

    private func makeTrips(order: TripFind?) -> TripBook {
        let trips = TripBook(folder: nil)
        var sheet = TripSheet()
        if let order {
            sheet.orders["a1"] = order.id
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

    func test剛收下講帶了什麼回來() {
        let desk = makeDesk(makeTrips(order: berry))
        desk.greet(now: now)
        XCTAssertEqual(desk.toast?.text.hasPrefix("他們從河邊回來了，帶了野莓"), true)
        desk.closeAll()
    }

    func test那顆沒出門照原本講物資() throws {
        let desk = makeDesk(makeTrips(order: nil))
        let gain = try XCTUnwrap(desk.snapshot?.lastGain)
        desk.greet(now: now)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gainFull(gain))
        desk.closeAll()
    }

    func test擺進部落與畫不出來的讓位子() {
        let trips = makeTrips(order: berry)
        // 對不到番茄的舊東西佔滿 6 格
        for find in TripFind.all.suffix(TripRule.shelfMax) {
            trips.show(.find(find), now: now)
        }
        let desk = makeDesk(trips)
        XCTAssertTrue(desk.trip.shelf.isEmpty)
        XCTAssertFalse(desk.trip.isFull)
        desk.trip.put(.find(berry), book: trips, now: now)
        XCTAssertEqual(trips.sheet.shelf, [berry.id])
        desk.trip.refresh(record(), book: trips, plots: [:], now: now)
        XCTAssertTrue(desk.trip.isShown(.find(berry)))
    }

    func test出門半頁的狀態與膠囊() {
        let desk = makeDesk(makeTrips(order: berry))
        guard var shot = desk.trips else { return XCTFail("沒有算出來") }
        XCTAssertEqual(TripSheetView.line(shot, place: .river), "這裡還有 7 樣沒看過")
        XCTAssertEqual(TripSheetView.peopleShort(shot, place: .river), 1)
        XCTAssertEqual(TripSheetView.peopleShort(shot, place: nil), 0)
        XCTAssertEqual(TripSheetView.line(shot, place: nil), WordsTrip.anyNote)
        XCTAssertEqual(TripCapsule.line(shot, stroll: .river), "讓他們自己挑")
        // 山上走到一半，河邊要等人變多
        shot.roads = TripRoads(open: [.forest, .mountain], left: [.mountain: 25])
        shot.next = shot.roads.next(.river)
        XCTAssertEqual(TripCapsule.line(shot, stroll: .river), "去山上，還要走 25 分鐘")
        XCTAssertEqual(
            TripSheetView.line(shot, place: .river),
            "這裡還有 7 樣沒看過，這趟他們會自己挑別的地方"
        )
        XCTAssertEqual(
            TripSheetView.line(shot, place: .mountain),
            "走到一半，還要 25 分鐘。這裡還有 8 樣沒看過"
        )
        // 哪裡都去不了
        shot.roads = TripRoads()
        shot.next = nil
        XCTAssertEqual(TripCapsule.line(shot, stroll: .river), "去河邊走走")
        XCTAssertEqual(TripSheetView.line(shot, place: nil), WordsTrip.nearKnown)
        XCTAssertEqual(TripSheetView.peopleShort(shot, place: nil), 1)
    }

    func test全部收掉時出門的半頁也收() {
        let desk = makeDesk(makeTrips(order: berry))
        desk.trip.panel = .plan
        desk.closeAll()
        XCTAssertNil(desk.trip.panel)
    }

    func test換了一天要重算() {
        let desk = makeDesk(makeTrips(order: berry))
        XCTAssertFalse(desk.trip.isStale(now: now))
        XCTAssertTrue(desk.trip.isStale(now: Moment.local(2026, 11, 4, 8)))
    }

    func test紀念物的日期是回答的時刻() {
        let answers = [4: TripAnswer(pick: 1, at: 42)]
        XCTAssertEqual(TripItemSheet.time(of: .drum, answers: answers), 42)
        XCTAssertNil(TripItemSheet.time(of: .seat, answers: answers))
    }

    func test發生過的事把帶回來的照時刻排進去() {
        let events: [TribeEvent] = [.era(.farming, time: 30), .era(.stone, time: 10)]
        let entries = TribeHistory.entries(events, found: [berry: 20])
        XCTAssertEqual(entries.map(\.time), [30, 20, 10])
        XCTAssertEqual(entries[1].text, "從河邊帶回野莓")
    }

    func test沒擺東西地平線不動擺了才讓() {
        func drop(_ items: [TripItem]) -> CGFloat {
            TripShelfRoom.drop(ground: 330, width: 402, displayScale: 3, items: items)
        }
        XCTAssertEqual(drop([]), 0)
        let moved = drop([.find(berry)])
        XCTAssertGreaterThan(moved, 0)
        // 十二格，一格最多是寬的 1／120
        XCTAssertLessThanOrEqual(moved, 402 / 120 * 12 + 0.01)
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
