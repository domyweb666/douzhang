@testable import Douzhang
import XCTest

/// 村民來問的事：什麼時候問、選了得到什麼。
final class TripAskTests: XCTestCase {
    private let forest = TripFind(place: .forest, tool: .bare, depth: 1)
    private let mountain = TripFind(place: .mountain, tool: .bare, depth: 1)
    private let evening = Moment.local(2026, 11, 3, 20)

    private func answers(_ picks: [Int: Int]) -> [Int: TripAnswer] {
        picks.reduce(into: [:]) { made, item in
            made[item.key] = TripAnswer(pick: item.value, at: evening + Double(item.key))
        }
    }

    /// 第 1 題在 11 月 3 日晚上答過了，現在問哪一題。
    private func next(_ lastTrip: Millis, _ now: Millis) -> Int? {
        TripAsk.next(answers([1: 0]), lastTrip: lastTrip, now: now)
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

    func test第一顆有出門的收下之後出第一題() {
        var trail = TripTrail()
        XCTAssertNil(trail.shot.ask)
        // 以前的番茄沒有出門：不問
        trail.keep(25)
        XCTAssertNil(trail.shot.ask)
        // 紮營也算出過門
        trail.keep(25, to: mountain)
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
        XCTAssertNil(TripAsk.next(answers([1: 0]), lastTrip: evening + 5000, now: back))
        XCTAssertNil(TripAsk.next(answers([1: 0, 2: 0]), lastTrip: back, now: back))
    }

    func test十二題都答完就沒有了() {
        let all = answers(Dictionary(uniqueKeysWithValues: (1 ... 12).map { ($0, 0) }))
        let later = Moment.local(2026, 11, 9, 9)
        XCTAssertNil(TripAsk.next(all, lastTrip: later, now: later))
        XCTAssertNil(TripAsk.next([:], lastTrip: nil, now: later))
    }

    func test前兩題不管怎麼選兩樣工具都有() {
        for first in 0 ... 1 {
            let one = TripAsk.gains(answers([1: first]))
            XCTAssertEqual(one.tools, first == 0 ? [.blade] : [.jar])
            for second in 0 ... 1 {
                let both = TripAsk.gains(answers([1: first, 2: second]))
                XCTAssertEqual(both.tools, [.blade, .jar])
                XCTAssertEqual(both.folk, second == 0 ? 1 : 0)
                XCTAssertEqual(both.keeps, second == 0 ? [] : [.carving])
            }
        }
        // 第 2 題的時刻比第 1 題早（合併兩台才會有）：照題號算，一樣兩樣都有
        let mixed = [1: TripAnswer(pick: 1, at: 9), 2: TripAnswer(pick: 0, at: 5)]
        XCTAssertEqual(TripAsk.gains(mixed).tools, [.blade, .jar])
    }

    func test得到的東西照回答的先後() {
        var made = answers([3: 1, 4: 0, 6: 1, 8: 0, 9: 0, 10: 0, 11: 1, 12: 1])
        made[7] = TripAnswer(pick: 1, at: evening + 99)
        let gains = TripAsk.gains(made)
        XCTAssertEqual(gains.hints, [.river, .forest, .mountain])
        XCTAssertEqual(gains.keeps, [.cane, .mountainFlag, .feather])
        XCTAssertEqual(gains.folk, 1)
        XCTAssertEqual(gains.tales.map(\.ask), [4, 9])
        XCTAssertEqual(gains.tales.first?.time, evening + 4)
    }

    func test題號選項不對的不算不當掉() {
        let odd = [99: TripAnswer(pick: 0, at: 1), 3: TripAnswer(pick: 7, at: 1)]
        XCTAssertEqual(TripAsk.gains(odd), TripGains())
    }
}
