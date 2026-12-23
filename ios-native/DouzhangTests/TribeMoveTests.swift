@testable import Douzhang
import XCTest

/// 測試用的一塊部落：紀錄加地塊，三個動作照 TribeLand 走，成功才換掉地塊。
struct TribeYardSample {
    var state: AppState
    var plots: [Int: TribePlot] = [:]

    init(_ amounts: [String: Int]) {
        state = TribeSample.have(amounts)
    }

    var shot: TribeSnapshot {
        TribeSample.shot(state, plots: plots)
    }

    func balance(_ typeId: String) -> Int? {
        shot.stocks.first { $0.id == typeId }?.balance
    }

    func built(_ plot: Int) -> TribeBuilt? {
        TribeSample.built(shot.plots[plot])
    }

    mutating func start(_ typeId: String, tier: Int, at plot: Int) -> Result<TribeDone, TribeFail> {
        let offer = TribeSample.offer(typeId, tier: tier)
        let now = TribeSample.now
        return keep(TribeLand.start(offer, at: plot, plots: plots, snapshot: shot, now: now))
    }

    mutating func give(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.give(at: plot, plots: plots, snapshot: shot, now: TribeSample.now))
    }

    mutating func clear(at plot: Int) -> Result<TribeDone, TribeFail> {
        keep(TribeLand.clear(at: plot, plots: plots, snapshot: shot))
    }

    private mutating func keep(
        _ result: Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>
    ) -> Result<TribeDone, TribeFail> {
        switch result {
        case let .success(moved):
            plots = moved.plots
            return .success(moved.done)
        case let .failure(fail):
            return .failure(fail)
        }
    }
}

/// 動工：先看能不能，再看付多少。
final class TribeStartTests: XCTestCase {
    func test沒有火不能動工() {
        var yard = TribeYardSample([:])
        XCTAssertEqual(yard.start("t1", tier: 0, at: 0), .failure(.noFire))
        XCTAssertTrue(yard.plots.isEmpty)
    }

    func test沒開的排範圍外有東西的地都不行() throws {
        var yard = TribeYardSample(["t2": 100])
        XCTAssertEqual(yard.start("t2", tier: 0, at: 12), .failure(.locked(.farming)))
        XCTAssertEqual(yard.start("t2", tier: 0, at: 18), .failure(.locked(.bronze)))
        XCTAssertEqual(yard.start("t2", tier: 0, at: 24), .failure(.locked(.iron)))
        XCTAssertEqual(yard.start("t2", tier: 0, at: 30), .failure(.locked(.city)))
        XCTAssertEqual(yard.start("t2", tier: 0, at: 36), .failure(.outOfRange))
        XCTAssertEqual(yard.start("t2", tier: 0, at: -1), .failure(.outOfRange))
        _ = try yard.start("t2", tier: 0, at: 0).get()
        XCTAssertEqual(yard.start("t2", tier: 0, at: 0), .failure(.taken))
        XCTAssertEqual(yard.plots.count, 1)
    }

    func test跳過順序同線第二個工地不在的標籤都不給蓋() throws {
        // 第一棟要 100 份：給 99，停在沒付完的工地
        var yard = TribeYardSample(["t2": 99])
        XCTAssertEqual(yard.start("t2", tier: 2, at: 0), .failure(.notOffered))
        XCTAssertEqual(yard.start("gone", tier: 1, at: 0), .failure(.notOffered))
        XCTAssertEqual(yard.start("t2", tier: 7, at: 0), .failure(.notOffered))
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.start("t2", tier: 1, at: 1), .failure(.notOffered))
        XCTAssertEqual(yard.start("t2", tier: 2, at: 1), .failure(.notOffered))
    }

    func test物資不夠會說差多少() {
        var small = TribeYardSample(["t2": 30])
        XCTAssertEqual(small.start("t2", tier: 0, at: 0), .failure(.short(need: 20)))
        XCTAssertEqual(small.start("t1", tier: 1, at: 0), .failure(.short(need: 1)))
        XCTAssertEqual(small.start("t1", tier: 0, at: 0), .failure(.short(need: 50)))
        XCTAssertTrue(small.plots.isEmpty)
    }

    func test小東西一次付滿當場蓋好() throws {
        var yard = TribeYardSample(["t2": 70])
        let done = try yard.start("t2", tier: 0, at: 4).get()
        XCTAssertEqual(done.deed, .started)
        XCTAssertEqual(done.plot, 4)
        XCTAssertTrue(done.finished)
        XCTAssertEqual(done.moved, 50)
        XCTAssertEqual(done.built.tier, 0)
        XCTAssertEqual(done.built.goods, .stone)
        XCTAssertEqual(done.built.tagName, "工作")
        XCTAssertTrue(done.built.isDone)
        XCTAssertEqual(yard.plots[4]?.doneAt, TribeSample.now)
        XCTAssertEqual(yard.shot.plots[4], .done(done.built))
        XCTAssertEqual(yard.balance("t2"), 20)
    }

    func test大房子有多少先送多少() throws {
        var yard = TribeYardSample(["t2": 60])
        let done = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(done.deed, .started)
        XCTAssertFalse(done.finished)
        XCTAssertEqual(done.moved, 60)
        XCTAssertEqual(done.built.paid, 60)
        XCTAssertEqual(done.built.cost, 100)
        XCTAssertEqual(done.built.share, 0.6, accuracy: 0.0001)
        XCTAssertEqual(yard.plots[0]?.startedAt, TribeSample.now)
        XCTAssertNil(yard.plots[0]?.doneAt)
        XCTAssertEqual(yard.shot.plots[0], .site(done.built))
        XCTAssertEqual(yard.balance("t2"), 0)
    }

    func test大房子物資夠就一次蓋好剩下的留在倉庫() throws {
        var yard = TribeYardSample(["t2": 500])
        let done = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(done.moved, 100)
        XCTAssertTrue(done.finished)
        XCTAssertEqual(yard.plots[0]?.doneAt, TribeSample.now)
        XCTAssertEqual(yard.balance("t2"), 400)
    }

    func test小東西可以重複蓋很多個() throws {
        var yard = TribeYardSample(["t2": 200])
        for plot in 0 ..< 4 {
            XCTAssertTrue(try yard.start("t2", tier: 0, at: plot).get().finished)
        }
        XCTAssertEqual(yard.start("t2", tier: 0, at: 4), .failure(.short(need: 50)))
        XCTAssertEqual(yard.shot.folk, 3)
        // 部落史每一條的編號都不一樣
        let ids = yard.shot.history.map(\.id).filter { $0.hasPrefix("built-") }
        XCTAssertEqual(Set(ids).count, 4)
    }
}

/// 鐵器、城邦各多開一排；一條線蓋完三棟之後還有第 4、5 棟。
final class TribeLateTests: XCTestCase {
    /// 每天 1200 分的 t1：時代不套每日上限，物資一天 480 份
    private func longRun(days: Int) -> TribeYardSample {
        var yard = TribeYardSample([:])
        yard.state = TribeSample.daily(days, len: 1200)
        return yard
    }

    func test鐵器第五排可以動工第六排要等城邦() throws {
        var iron = longRun(days: 10)
        XCTAssertEqual(iron.shot.era, .iron)
        XCTAssertEqual(iron.shot.plots[24], .empty)
        XCTAssertEqual(iron.shot.plots[29], .empty)
        XCTAssertEqual(iron.shot.plots[30], .locked(.city))
        XCTAssertTrue(try iron.start("t1", tier: 0, at: 24).get().finished)
        XCTAssertTrue(try iron.start("t1", tier: 0, at: 29).get().finished)
        XCTAssertEqual(iron.start("t1", tier: 0, at: 30), .failure(.locked(.city)))
        XCTAssertEqual(iron.start("t1", tier: 0, at: 35), .failure(.locked(.city)))
        XCTAssertEqual(iron.plots.keys.sorted(), [24, 29])
    }

    func test城邦第六排可以動工() throws {
        var city = longRun(days: 25)
        XCTAssertEqual(city.shot.era, .city)
        XCTAssertEqual(city.shot.plots[35], .empty)
        XCTAssertTrue(try city.start("t1", tier: 0, at: 30).get().finished)
        XCTAssertTrue(try city.start("t1", tier: 1, at: 35).get().finished)
        XCTAssertEqual(city.start("t1", tier: 0, at: 36), .failure(.outOfRange))
        XCTAssertEqual(city.built(35)?.tier, 1)
    }

    func test蓋完三棟出第四棟再來第五棟不看時代() {
        // 石器時代、倉庫是空的：選單照樣列下一棟，只看那條線蓋到第幾棟
        var yard = TribeYardSample([:])
        yard.state = TribeSample.oneDay([November.bean(3, 9, 0, len: 30, typeId: "t2")])
        yard.plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2),
            2: TribeSample.plot("t2", tier: 3),
        ]
        XCTAssertEqual(yard.shot.era, .stone)
        let fourth = yard.shot.offers.filter { $0.typeId == "t2" }
        XCTAssertEqual(fourth.map(\.tier), [4, 0])
        XCTAssertEqual(fourth.first?.cost, 4800)
        XCTAssertEqual(yard.start("t2", tier: 5, at: 3), .failure(.notOffered))
        yard.plots[3] = TribeSample.plot("t2", tier: 4, paid: 100)
        XCTAssertEqual(yard.shot.offers.filter { $0.typeId == "t2" }.map(\.tier), [0])
        XCTAssertEqual(yard.built(3)?.cost, 4800)
        yard.plots[3] = TribeSample.plot("t2", tier: 4)
        let fifth = yard.shot.offers.filter { $0.typeId == "t2" }
        XCTAssertEqual(fifth.map(\.tier), [5, 0])
        XCTAssertEqual(fifth.first?.cost, 9600)
        XCTAssertEqual(yard.built(2)?.laterFirst, true)
        yard.plots[4] = TribeSample.plot("t2", tier: 5)
        XCTAssertEqual(yard.shot.offers.filter { $0.typeId == "t2" }.map(\.tier), [0])
        XCTAssertEqual(yard.built(4)?.cost, 9600)
        XCTAssertEqual(yard.built(4)?.isDone, true)
    }
}

/// 送物資、拆掉、不蓋了。
final class TribeGiveTests: XCTestCase {
    func test送到滿或送光() throws {
        var yard = TribeYardSample(["t2": 40])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        // 又專注了 35 分：差 60，只有 35
        yard.state = TribeSample.have(["t2": 75])
        XCTAssertEqual(yard.built(0)?.canGive, 35)
        let part = try yard.give(at: 0).get()
        XCTAssertEqual(part.deed, .gave)
        XCTAssertEqual(part.moved, 35)
        XCTAssertFalse(part.finished)
        XCTAssertEqual(part.built.paid, 75)
        XCTAssertNil(yard.plots[0]?.doneAt)
        // 再 145 分：差 25，送 25 就蓋好
        yard.state = TribeSample.have(["t2": 220])
        let last = try yard.give(at: 0).get()
        XCTAssertEqual(last.moved, 25)
        XCTAssertTrue(last.finished)
        XCTAssertTrue(last.built.isDone)
        XCTAssertEqual(yard.plots[0]?.doneAt, TribeSample.now)
        XCTAssertEqual(yard.shot.plots[0], .done(last.built))
        XCTAssertEqual(yard.balance("t2"), 120)
    }

    func test蓋好的沒物資的空地都送不了() throws {
        var yard = TribeYardSample(["t2": 350])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.start("t2", tier: 2, at: 1).get()
        XCTAssertEqual(yard.give(at: 0), .failure(.alreadyDone))
        XCTAssertEqual(yard.give(at: 1), .failure(.nothingToGive))
        XCTAssertEqual(yard.give(at: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.give(at: 12), .failure(.nothingHere))
        XCTAssertEqual(yard.give(at: 99), .failure(.outOfRange))
        XCTAssertEqual(yard.clear(at: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.clear(at: 99), .failure(.outOfRange))
    }

    func test拆掉蓋好的全部退回() throws {
        var yard = TribeYardSample(["t2": 100])
        let made = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.balance("t2"), 0)
        let done = try yard.clear(at: 0).get()
        XCTAssertEqual(done.deed, .cleared)
        XCTAssertEqual(done.moved, 100)
        XCTAssertFalse(done.finished)
        // 帶的是拆掉之前的樣子
        XCTAssertEqual(done.built, made.built)
        XCTAssertTrue(yard.plots.isEmpty)
        XCTAssertEqual(yard.balance("t2"), 100)
        XCTAssertEqual(yard.shot.plots[0], .empty)
    }

    func test不蓋了退回已經付的() throws {
        var yard = TribeYardSample(["t2": 60])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        let done = try yard.clear(at: 0).get()
        XCTAssertEqual(done.moved, 60)
        XCTAssertFalse(done.finished)
        XCTAssertEqual(yard.balance("t2"), 60)
    }

    func test有後面一棟時要先拆後面的() throws {
        var yard = TribeYardSample(["t2": 1200])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        _ = try yard.start("t2", tier: 2, at: 1).get()
        XCTAssertEqual(yard.built(0)?.laterFirst, true)
        XCTAssertEqual(yard.clear(at: 0), .failure(.laterFirst))
        XCTAssertEqual(yard.plots.count, 2)
        XCTAssertEqual(try yard.clear(at: 1).get().moved, 900)
        XCTAssertEqual(try yard.clear(at: 0).get().moved, 100)
        XCTAssertEqual(yard.balance("t2"), 1200)
    }

    func test拆掉第一棟之後選單又出第一棟() throws {
        var yard = TribeYardSample(["t2": 300])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.shot.offers.filter { $0.typeId == "t2" }.map(\.tier), [2, 0])
        _ = try yard.clear(at: 0).get()
        XCTAssertEqual(yard.shot.offers.filter { $0.typeId == "t2" }.map(\.tier), [1, 0])
        XCTAssertTrue(try yard.start("t2", tier: 1, at: 5).get().finished)
    }
}
