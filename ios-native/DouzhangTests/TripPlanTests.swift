@testable import Douzhang
import XCTest

/// 出發時怎麼抽：抽得到哪些、接著走哪一樣、選的地點、機會平不平均。
final class TripPlanTests: XCTestCase {
    private let river = TripFind(place: .river, number: 1)
    private let deep = TripFind(place: .river, number: 5)
    private let forest = TripFind(place: .forest, number: 2)
    private let mountain = TripFind(place: .mountain, number: 3)

    /// 每個地點的前四樣都帶回來了，部落只有一個人。
    private func nearDone() -> TripTrail {
        var trail = TripTrail()
        for find in TripFind.all where find.number <= TripRule.soloFinds {
            trail.keep(50, to: find)
        }
        return trail
    }

    /// 同一個狀況抽很多次，每一樣各抽到幾次。
    private func tally(_ trail: TripTrail, rounds: Int = 4000) -> [TripFind: Int] {
        let plan = trail.plan
        var dice = TripDice(seed: 1)
        var counts: [TripFind: Int] = [:]
        for _ in 0 ..< rounds {
            guard let find = plan.draw(trail.chosen, using: &dice) else { continue }
            counts[find, default: 0] += 1
        }
        return counts
    }

    // MARK: 池子

    func test一個人只抽得到前四樣() {
        var trail = TripTrail()
        trail.chosen = .river
        XCTAssertEqual(tally(trail).keys.map(\.number).sorted(), [1, 2, 3, 4])
        XCTAssertEqual(trail.shot.peopleShort(.river), 1)
        XCTAssertEqual(trail.shot.peopleShort(.mountain), 3)
        // 兩個人：河邊全部抽得到，山上還不行
        trail.build(smalls: 2)
        XCTAssertEqual(tally(trail).keys.map(\.number).sorted(), Array(1 ... 8))
        XCTAssertEqual(trail.shot.peopleShort(.river), 0)
        trail.chosen = .mountain
        XCTAssertEqual(tally(trail).keys.map(\.number).sorted(), [1, 2, 3, 4])
        XCTAssertEqual(trail.shot.peopleShort(.mountain), 2)
    }

    func test只抽還沒帶回來的() {
        var trail = TripTrail()
        trail.chosen = .river
        for number in [1, 2, 4] {
            trail.keep(15, to: TripFind(place: .river, number: number))
        }
        XCTAssertEqual(Array(tally(trail).keys), [TripFind(place: .river, number: 3)])
        XCTAssertEqual(trail.shot.unseen(.river), 5)
    }

    func test一路抽到全部看完不會重複() {
        var trail = TripTrail()
        trail.build(smalls: 6)
        var dice = TripDice(seed: 5)
        for count in 1 ... TripFind.all.count {
            guard let find = trail.plan.draw(nil, using: &dice) else {
                return XCTFail("第 \(count) 趟抽不到")
            }
            XCTAssertNil(trail.shot.found[find])
            trail.keep(50, to: find)
            XCTAssertEqual(trail.shot.found.count, count)
        }
        XCTAssertNil(trail.plan.draw(nil, using: &dice))
        XCTAssertNil(trail.shot.next)
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.river, times: 1))
        trail.chosen = .mountain
        XCTAssertNil(trail.plan.draw(.mountain, using: &dice))
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.mountain, times: 2))
    }

    // MARK: 接著走

    func test走到一半接著走不重抽() {
        var trail = TripTrail()
        trail.chosen = .mountain
        trail.keep(25, to: mountain)
        XCTAssertEqual(Array(tally(trail).keys), [mountain])
        XCTAssertEqual(trail.shot.next, TripNext(place: .mountain, left: 25))
        // 沒選地點：走到一半的先接著走
        trail.chosen = nil
        XCTAssertEqual(Array(tally(trail).keys), [mountain])
        XCTAssertEqual(trail.shot.next, TripNext(place: .mountain, left: 25))
        // 選了別的地方就去別的地方
        trail.chosen = .river
        XCTAssertEqual(Set(tally(trail).keys.map(\.place)), [.river])
        XCTAssertEqual(trail.shot.next, TripNext(place: .river))
    }

    func test好幾樣走到一半走剩最少的() {
        var trail = TripTrail()
        trail.keep(10, to: mountain)
        trail.keep(30, to: TripFind(place: .mountain, number: 1))
        trail.chosen = .mountain
        XCTAssertEqual(Array(tally(trail).keys), [TripFind(place: .mountain, number: 1)])
        XCTAssertEqual(trail.shot.roads.left, [.mountain: 20])
        // 別的地點剩更少，讓他們自己挑時先走那裡
        trail.keep(10, to: forest)
        trail.chosen = nil
        XCTAssertEqual(trail.shot.next, TripNext(place: .forest, left: 15))
        XCTAssertEqual(Array(tally(trail).keys), [forest])
    }

    func test走到一半拆了房子還是走得完() {
        var trail = TripTrail()
        trail.build(smalls: 2)
        trail.keep(10, to: deep)
        trail.build(smalls: 0)
        XCTAssertEqual(trail.shot.next, TripNext(place: .river, left: 5))
        trail.keep(5, to: deep)
        XCTAssertEqual(trail.end, .found(deep))
        // 帶回來的不會因為人變少不見，其他的又抽不到了
        XCTAssertNotNil(trail.shot.found[deep])
        trail.chosen = .river
        XCTAssertEqual(tally(trail).keys.map(\.number).sorted(), [1, 2, 3, 4])
    }

    // MARK: 地點

    func test沒選地點每個地點都會去() {
        let counts = tally(TripTrail())
        XCTAssertEqual(Set(counts.keys.map(\.place)), Set(TripPlace.allCases))
        XCTAssertEqual(TripTrail().shot.next, TripNext())
    }

    func test選的地點看完就去別處() {
        var trail = TripTrail()
        trail.chosen = .river
        for number in 1 ... TripRule.soloFinds {
            trail.keep(15, to: TripFind(place: .river, number: number))
        }
        XCTAssertEqual(trail.shot.roads.open, [.forest, .mountain])
        XCTAssertEqual(trail.shot.next, TripNext())
        XCTAssertEqual(Set(tally(trail).keys.map(\.place)), [.forest, .mountain])
    }

    /// 剩下的都要人多一點：沒有出門紀錄，也算走熟路，提問才不會停住。
    func test人不夠哪裡都抽不到時照樣問下一題() {
        var trail = nearDone()
        XCTAssertNil(trail.shot.next)
        XCTAssertTrue(tally(trail, rounds: 5).isEmpty)
        // 兩題都答過，選的都不多人：第 1 題石刀、第 2 題老人
        let answered = trail.time + 1
        trail.sheet.answers = [
            1: TripAnswer(pick: 0, at: answered),
            2: TripAnswer(pick: 1, at: answered),
        ]
        trail.now = Moment.local(2026, 11, 4, 9)
        XCTAssertNil(trail.shot.ask)
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.river, times: 1))
        XCTAssertEqual(trail.shot.ask, 3)
    }

    // MARK: 亂數

    func test同一個種子結果固定換了種子會不一樣() {
        func line(_ seed: UInt64) -> [TripFind?] {
            let plan = TripTrail().plan
            var dice = TripDice(seed: seed)
            return (0 ..< 40).map { _ in plan.draw(nil, using: &dice) }
        }
        XCTAssertEqual(line(3), line(3))
        XCTAssertNotEqual(line(3), line(4))
    }

    /// 種子固定，所以這條不會時好時壞。
    func test機會大致平均() {
        var trail = TripTrail()
        trail.build(smalls: 6)
        trail.chosen = .forest
        let picked = tally(trail, rounds: 16000)
        XCTAssertEqual(picked.count, 8)
        for (find, count) in picked {
            XCTAssertEqual(Double(count), 2000, accuracy: 200, find.id)
        }
        trail.chosen = nil
        var places: [TripPlace: Int] = [:]
        for (find, count) in tally(trail, rounds: 15000) {
            places[find.place, default: 0] += count
        }
        for place in TripPlace.allCases {
            let count = Double(places[place, default: 0])
            XCTAssertEqual(count, 5000, accuracy: 300, place.rawValue)
        }
    }
}

/// 人數怎麼算、編號對不對得回來。
final class TripTypesTests: XCTestCase {
    func test人數是房子加提問留下來的人不設上限() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.people, 1)
        trail.build(smalls: 3)
        for tier in 1 ... 5 {
            trail.plots[tier + 5] = TribeSample.plot("t3", tier: tier)
        }
        // 還在蓋的不算
        trail.plots[20] = TribeSample.plot("t4", tier: 1, paid: 60)
        XCTAssertEqual(trail.shot.people, 1 + 1 + 15)
        trail.sheet.answers = [
            2: TripAnswer(pick: 0, at: trail.now),
            3: TripAnswer(pick: 0, at: trail.now),
        ]
        XCTAssertEqual(trail.shot.people, 19)
    }

    func test編號來回一樣而且不重複() {
        XCTAssertEqual(TripFind.all.count, 24)
        XCTAssertEqual(TripRule.finds.count, 24)
        XCTAssertEqual(TripRule.items.count, 24 + TripKeep.allCases.count)
        for find in TripFind.all {
            XCTAssertEqual(TripFind(id: find.id), find)
            XCTAssertEqual(TripRule.finds[find.id], find)
        }
        for (id, item) in TripRule.items {
            XCTAssertEqual(TripItem(id: id), item)
        }
        for odd in ["river-0", "river-9", "river-01", "river-bare-1"] {
            XCTAssertNil(TripFind(id: odd), odd)
        }
    }
}
