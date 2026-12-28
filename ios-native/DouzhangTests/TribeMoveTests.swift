@testable import Douzhang
import XCTest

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

    func test還沒開的排蓋過的有工地的都不給蓋() throws {
        var yard = TribeYardSample(["t2": 500, "t4": 500])
        XCTAssertEqual(yard.start("t2", tier: 2, at: 0), .failure(.notOffered))
        XCTAssertEqual(yard.start("t2", tier: 7, at: 0), .failure(.notOffered))
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.start("t2", tier: 1, at: 1), .failure(.notOffered))
        // 以前的工地：那一樣要在原地送完，不能另外再蓋一間
        yard.plots[2] = TribeSample.plot("t4", tier: 1, paid: 10)
        XCTAssertEqual(yard.start("t4", tier: 1, at: 1), .failure(.notOffered))
    }

    func test物資不夠會說差多少() {
        var small = TribeYardSample(["t2": 30])
        XCTAssertEqual(small.start("t2", tier: 0, at: 0), .failure(.short(need: 20)))
        // 大房子兩種一起算：糧食 60、陶土 40 都沒有；石頭有 30，還差 30 與木材 40
        XCTAssertEqual(small.start("t1", tier: 1, at: 0), .failure(.short(need: 100)))
        XCTAssertEqual(small.start("t2", tier: 1, at: 0), .failure(.short(need: 70)))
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

    func test大房子兩種一次付清當場蓋好() throws {
        var yard = TribeYardSample(["t2": 60, "t4": 40])
        let done = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(done.deed, .started)
        XCTAssertTrue(done.finished)
        XCTAssertEqual(done.moved, 100)
        XCTAssertEqual(done.built.parts, [.stone: 60, .wood: 40])
        XCTAssertEqual(done.built.share, 1)
        XCTAssertEqual(yard.plots[0]?.startedAt, TribeSample.now)
        XCTAssertEqual(yard.plots[0]?.doneAt, TribeSample.now)
        XCTAssertEqual(yard.shot.plots[0], .done(done.built))
        XCTAssertEqual(yard.balance("t2"), 0)
        XCTAssertEqual(yard.balance("t4"), 0)
    }

    func test差一種就蓋不成一份都不收() {
        var yard = TribeYardSample(["t2": 500, "t4": 39])
        XCTAssertEqual(yard.start("t2", tier: 1, at: 0), .failure(.short(need: 1)))
        XCTAssertTrue(yard.plots.isEmpty)
        XCTAssertEqual(yard.balance("t2"), 500)
        XCTAssertEqual(yard.balance("t4"), 39)
    }

    func test大房子付完剩下的留在倉庫() throws {
        var yard = TribeYardSample(["t2": 500, "t4": 500])
        _ = try yard.start("t2", tier: 1, at: 0).get()
        XCTAssertEqual(yard.balance("t2"), 440)
        XCTAssertEqual(yard.balance("t4"), 460)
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

/// 鐵器、城邦各多開一排；以前蓋到第幾棟，那一排就開著。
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
        // 第一棟還要陶土
        let clay = November.bean(26, 8, 0, len: 60, typeId: TreeSample.custom)
        city.state.days[Sample.key(26)] = November.day(clay)
        XCTAssertEqual(city.shot.era, .city)
        XCTAssertEqual(city.shot.plots[35], .empty)
        XCTAssertTrue(try city.start("t1", tier: 0, at: 30).get().finished)
        XCTAssertTrue(try city.start("t1", tier: 1, at: 35).get().finished)
        XCTAssertEqual(city.start("t1", tier: 0, at: 36), .failure(.outOfRange))
        XCTAssertEqual(city.built(35)?.tier, 1)
    }

    func test以前蓋到第三棟第三排就開著第四排要另外開() {
        // 石器時代、倉庫是空的：只看那條線蓋到第幾棟
        var yard = TribeYardSample([:])
        yard.state = TribeSample.oneDay([November.bean(3, 9, 0, len: 30, typeId: "t2")])
        yard.plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2),
            2: TribeSample.plot("t2", tier: 3),
        ]
        func tiers(_ god: TribeGod) -> [Int] {
            yard.shot.offers.filter { $0.god == god }.map(\.tier).sorted()
        }
        XCTAssertEqual(yard.shot.era, .stone)
        XCTAssertEqual(tiers(.forge), [0])
        XCTAssertEqual(tiers(.stars), [0, 1, 2, 3])
        XCTAssertEqual(yard.start("t2", tier: 4, at: 3), .failure(.notOffered))
        // 以前就在蓋的第四棟：照它自己的價錢
        yard.plots[3] = TribeSample.plot("t2", tier: 4, paid: 100)
        XCTAssertEqual(tiers(.forge), [0])
        XCTAssertEqual(yard.built(3)?.cost, 900)
        XCTAssertEqual(tiers(.stars), [0, 1, 2, 3, 4])
        yard.plots[3] = TribeSample.plot("t2", tier: 4)
        yard.plots[4] = TribeSample.plot("t2", tier: 5)
        XCTAssertEqual(tiers(.forge), [0])
        XCTAssertEqual(yard.built(4)?.cost, 1200)
        XCTAssertEqual(yard.built(4)?.isDone, true)
        XCTAssertEqual((0 ..< 5).map { yard.built($0)?.isRooted }, [true, true, true, true, true])
    }
}

/// 送物資到以前的工地、拆掉、不蓋了。
final class TribeGiveTests: XCTestCase {
    func test送到滿或送光() throws {
        // 工地已經送了 40，倉庫有 35：差 60
        var yard = TribeYardSample(["t2": 75])
        yard.plots[0] = TribeSample.plot("t2", tier: 1, paid: 40)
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

    func test蓋好的沒物資的空地都送不了() {
        // 蓋好一棟（100）、另一棟送了 20：倉庫剛好用完
        var yard = TribeYardSample(["t2": 120])
        yard.plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2, paid: 20),
        ]
        XCTAssertEqual(yard.give(at: 0), .failure(.alreadyDone))
        XCTAssertEqual(yard.give(at: 1), .failure(.nothingToGive))
        XCTAssertEqual(yard.give(at: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.give(at: 12), .failure(.nothingHere))
        XCTAssertEqual(yard.give(at: 99), .failure(.outOfRange))
        XCTAssertEqual(yard.clear(at: 2), .failure(.nothingHere))
        XCTAssertEqual(yard.clear(at: 99), .failure(.outOfRange))
    }

    func test拆掉小東西全部退回() throws {
        var yard = TribeYardSample(["t2": 100])
        let made = try yard.start("t2", tier: 0, at: 0).get()
        XCTAssertEqual(yard.balance("t2"), 50)
        let done = try yard.clear(at: 0).get()
        XCTAssertEqual(done.deed, .cleared)
        XCTAssertEqual(done.moved, 50)
        XCTAssertFalse(done.finished)
        // 帶的是拆掉之前的樣子
        XCTAssertEqual(done.built, made.built)
        XCTAssertTrue(yard.plots.isEmpty)
        XCTAssertEqual(yard.balance("t2"), 100)
        XCTAssertEqual(yard.shot.plots[0], .empty)
    }

    func test不蓋了退回已經付的清單又有那一棟() throws {
        var yard = TribeYardSample(["t2": 60])
        yard.plots[0] = TribeSample.plot("t2", tier: 1, paid: 60)
        XCTAssertNil(yard.shot.offer("forge:1"))
        let done = try yard.clear(at: 0).get()
        XCTAssertEqual(done.moved, 60)
        XCTAssertFalse(done.finished)
        XCTAssertEqual(yard.balance("t2"), 60)
        XCTAssertNotNil(yard.shot.offer("forge:1"))
    }

    func test三十樣蓋好不能拆自訂標籤的舊房子可以() throws {
        var yard = TribeYardSample(["t2": 400, TreeSample.custom: 100])
        yard.plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2),
            2: TribeSample.plot(TreeSample.custom, tier: 1),
        ]
        XCTAssertEqual(yard.clear(at: 0), .failure(.rooted))
        XCTAssertEqual(yard.clear(at: 1), .failure(.rooted))
        XCTAssertEqual(yard.balance("t2"), 0)
        XCTAssertEqual(yard.built(2)?.isRooted, false)
        XCTAssertEqual(try yard.clear(at: 2).get().moved, 100)
        XCTAssertEqual(yard.balance(TreeSample.custom), 100)
        XCTAssertEqual(yard.plots.keys.sorted(), [0, 1])
    }
}
