@testable import Douzhang
import XCTest

/// 去得了哪裡、幾個人、村民自己挑路。
final class TripPlanTests: XCTestCase {
    private let riverNear = TripFind(place: .river, tool: .bare, depth: 1)
    private let riverDeep = TripFind(place: .river, tool: .bare, depth: 2)
    private let forest = TripFind(place: .forest, tool: .bare, depth: 1)
    private let mountain = TripFind(place: .mountain, tool: .bare, depth: 1)

    /// 近處全部帶回來了，兩樣工具都有，部落只有一個人。
    private func nearDone() -> TripTrail {
        var trail = TripTrail()
        trail.learnTools()
        for find in TripFind.all where find.depth == 1 {
            trail.keep(50, to: find)
        }
        return trail
    }

    func test工具一開始只有空手有火才有火把() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.tools, [.bare])
        let torch = TripFind(place: .river, tool: .torch, depth: 1)
        XCTAssertFalse(TripPlan.canGo(torch, trail.shot))
        trail.keep(25)
        XCTAssertEqual(trail.shot.tools, [.bare, .torch])
        XCTAssertTrue(TripPlan.canGo(torch, trail.shot))
        trail.learnTools()
        XCTAssertEqual(trail.shot.tools, TripTool.allCases)
    }

    func test深處要近處帶回來而且人夠多() {
        var trail = TripTrail()
        trail.build(smalls: 2)
        XCTAssertEqual(trail.shot.people, 2)
        // 人夠、近處沒發現
        XCTAssertFalse(TripPlan.canGo(riverDeep, trail.shot))
        XCTAssertEqual(TripPlan.peopleShort(riverDeep, trail.shot), 0)
        // 近處發現了、人不夠
        trail.keep(15, to: riverNear)
        trail.build(smalls: 0)
        XCTAssertFalse(TripPlan.canGo(riverDeep, trail.shot))
        XCTAssertEqual(TripPlan.peopleShort(riverDeep, trail.shot), 1)
        // 兩個都有
        trail.build(smalls: 2)
        XCTAssertTrue(TripPlan.canGo(riverDeep, trail.shot))
        XCTAssertEqual(TripPlan.peopleShort(riverDeep, trail.shot), 0)
        // 已經帶回來的去不了
        XCTAssertFalse(TripPlan.canGo(riverNear, trail.shot))
        XCTAssertEqual(TripPlan.peopleShort(riverNear, trail.shot), 0)
    }

    func test拆房子深處關掉走到一半的還在() {
        var trail = TripTrail()
        trail.plots = [0: TribeSample.plot("t2", tier: 1)]
        trail.keep(15, to: riverNear)
        trail.keep(20, to: riverDeep)
        XCTAssertEqual(trail.shot.plan, riverDeep)
        trail.plots = [:]
        XCTAssertFalse(TripPlan.canGo(riverDeep, trail.shot))
        XCTAssertEqual(trail.shot.walked, [riverDeep: 20])
        XCTAssertNotEqual(trail.shot.plan, riverDeep)
        trail.plots = [0: TribeSample.plot("t2", tier: 1)]
        trail.keep(10, to: riverDeep)
        XCTAssertEqual(trail.end, .found(riverDeep))
        // 帶回來的不會因為拆房子不見
        trail.plots = [:]
        XCTAssertNotNil(trail.shot.found[riverDeep])
    }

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

    func test自己挑路先走完一半的再近處再深處() {
        var trail = TripTrail()
        XCTAssertEqual(trail.shot.plan, riverNear)
        // 兩條都走到一半：剩最少的先，不照表的順序
        trail.keep(5, to: riverNear)
        trail.keep(42, to: mountain)
        XCTAssertEqual(trail.shot.plan, mountain)
        trail.keep(50, to: mountain)
        XCTAssertEqual(trail.shot.plan, riverNear)
        trail.keep(15, to: riverNear)
        // 同一個地點先換工具，近處都走過才輪到下一個地點
        XCTAssertEqual(trail.shot.plan, TripFind(place: .river, tool: .torch, depth: 1))
        var done = nearDone()
        done.build(smalls: 6)
        XCTAssertEqual(done.shot.people, 4)
        XCTAssertEqual(done.shot.plan, riverDeep)
    }

    func test選過的優先到帶回來或去不了為止() {
        var trail = TripTrail()
        trail.chosen = forest
        trail.keep(5, to: mountain)
        XCTAssertEqual(trail.shot.plan, forest)
        trail.keep(25, to: forest)
        XCTAssertEqual(trail.shot.plan, mountain)
        trail.chosen = TripFind(place: .forest, tool: .bare, depth: 2)
        XCTAssertEqual(trail.shot.plan, mountain)
    }

    func test全部看完沒有下一趟之後收的是走熟了() {
        var trail = TripTrail()
        trail.learnTools()
        trail.build(smalls: 6)
        for find in TripFind.all {
            XCTAssertNotNil(trail.shot.plan)
            trail.keep(100, to: find)
            XCTAssertEqual(trail.end, .found(find))
        }
        XCTAssertEqual(trail.shot.found.count, 24)
        XCTAssertNil(trail.shot.plan)
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.river, times: 1))
        trail.chosen = mountain
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.mountain, times: 2))
    }

    /// 只差人數、哪裡都去不了的人：那幾顆沒有出門紀錄，也算走熟路，提問才不會停住。
    func test哪裡都去不了時照樣問下一題() {
        var trail = nearDone()
        XCTAssertNil(trail.shot.plan)
        let answered = trail.time + 1
        trail.learnTools(at: answered)
        trail.now = Moment.local(2026, 11, 4, 9)
        XCTAssertNil(trail.shot.ask)
        trail.keep(25)
        XCTAssertEqual(trail.end, .familiar(.river, times: 1))
        XCTAssertEqual(trail.shot.ask, 3)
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
        XCTAssertNil(TripFind(id: "river-bare-3"))
    }
}
