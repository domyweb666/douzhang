@testable import Douzhang
import XCTest

/// 村民來問的事：什麼時候問、選了得到什麼。
final class TripAskTests: XCTestCase {
    private let evening = Moment.local(2026, 11, 3, 20)

    private func answers(_ picks: [Int: Int]) -> [Int: TripAnswer] {
        picks.reduce(into: [:]) { made, item in
            made[item.key] = TripAnswer(pick: item.value, time: evening + Double(item.key))
        }
    }

    /// 第 1 題在 11 月 3 日晚上答過了，現在問哪一題。
    private func next(_ lastTrip: Millis, _ now: Millis) -> Int? {
        TripAsk.next(answers([1: 0]), trips: 2, lastTrip: lastTrip, now: now)
    }

    func test十二題照順序每題兩個選項() {
        XCTAssertEqual(TripAsk.all.map(\.id), Array(1 ... 12))
        XCTAssertTrue(TripAsk.all.allSatisfy { $0.options.count == 2 })
        XCTAssertTrue(TripAsk.all.allSatisfy { $0.options.allSatisfy { !$0.isEmpty } })
        XCTAssertNil(TripAsk.question(0))
        XCTAssertNil(TripAsk.question(13))
        // 每樣紀念物剛好在一個選項裡
        let perks = TripAsk.all.flatMap { $0.options.flatMap { $0 } }
        let keeps = perks.compactMap { perk -> TripKeep? in
            guard case let .keep(keep) = perk else { return nil }
            return keep
        }
        XCTAssertEqual(keeps.count, TripKeep.allCases.count)
        XCTAssertEqual(Set(keeps), Set(TripKeep.allCases))
    }

    func test第二趟收下之後出第一題() {
        var trail = TripTrail()
        XCTAssertNil(trail.shot.ask)
        // 以前的番茄沒有出門：不算
        trail.keep(25)
        trail.keep(25, "0,1||")
        XCTAssertNil(trail.shot.ask)
        // 紮營也算出過門
        trail.keep(5, "0,2||")
        XCTAssertEqual(trail.shot.ask, 1)
        // 不回答就一直在
        trail.now = Moment.local(2026, 11, 9, 9)
        XCTAssertEqual(trail.shot.ask, 1)
    }

    func test下一題要隔天而且又收過一顆() {
        let morning = Moment.local(2026, 11, 4, 9)
        let late = evening + 30 * Moment.minute
        // 同一天又收了一顆
        XCTAssertNil(next(late, late + Moment.minute))
        // 隔天但沒再收
        XCTAssertNil(next(evening - Moment.minute, morning))
        // 隔天，回答之後收過
        XCTAssertEqual(next(late, morning), 2)
        XCTAssertEqual(next(morning, morning), 2)
        // 剛過午夜就是隔天
        XCTAssertEqual(next(late, Moment.local(2026, 11, 4, 0)), 2)
    }

    func test時鐘往回調不重問答過的() {
        let back = Moment.local(2026, 11, 1, 9)
        XCTAssertNil(next(evening + 5000, back))
        XCTAssertNil(next(back, back))
    }

    func test十二題都答完就沒有了() {
        let all = answers(Dictionary(uniqueKeysWithValues: (1 ... 12).map { ($0, 0) }))
        let later = Moment.local(2026, 11, 9, 9)
        XCTAssertNil(TripAsk.next(all, trips: 9, lastTrip: later, now: later))
        XCTAssertNil(TripAsk.next([:], trips: 0, lastTrip: nil, now: later))
    }

    private func keeps(_ picks: [Int: Int]) -> [TripItem] {
        TripAsk.gains(answers(picks)).keeps.map(\.item)
    }

    func test頭兩題得到石刀水罐與人或一段日記() {
        XCTAssertEqual(keeps([1: 0]), [.keep(.blade)])
        XCTAssertEqual(keeps([1: 1]), [.keep(.jar)])
        // 第二題不管選哪個都拿到剩下那樣
        XCTAssertEqual(keeps([1: 0, 2: 0]), [.keep(.blade), .keep(.jar)])
        XCTAssertEqual(keeps([1: 1, 2: 1]), [.keep(.jar), .keep(.blade)])
        XCTAssertEqual(TripAsk.gains(answers([1: 0, 2: 0])).folk, 1)
        let old = TripAsk.gains(answers([1: 1, 2: 1]))
        XCTAssertEqual(old.folk, 0)
        XCTAssertEqual(old.tales.map(\.ask), [2])
        XCTAssertEqual(TripAsk.perks(2, pick: 0, answers([1: 0])), [.keep(.jar), .folk])
        XCTAssertEqual(TripAsk.perks(13, pick: 0, [:]), [])
        XCTAssertEqual(TripAsk.perks(3, pick: 7, [:]), [])
    }

    func test得到的東西照回答的先後() {
        var made = answers([3: 1, 4: 0, 5: 0, 6: 1, 8: 0, 9: 0, 10: 0, 11: 1, 12: 1])
        made[7] = TripAnswer(pick: 1, time: evening + 99)
        let gains = TripAsk.gains(made)
        XCTAssertEqual(gains.hints, [.river, .forest, .mountain])
        let items: [TripItem] = [.keep(.cane), .keep(.mountainFlag), .keep(.feather)]
        XCTAssertEqual(gains.keeps.map(\.item), items)
        XCTAssertEqual(gains.folk, 1)
        XCTAssertEqual(gains.tales.map(\.ask), [4, 9])
        XCTAssertEqual(gains.tales.first?.time, evening + 4)
    }

    func test題號選項不對的不算不當掉() {
        let odd = [99: TripAnswer(pick: 0, time: 1), 3: TripAnswer(pick: 7, time: 1)]
        XCTAssertEqual(TripAsk.gains(odd), TripGains())
    }
}
