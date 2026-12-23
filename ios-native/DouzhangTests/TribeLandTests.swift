@testable import Douzhang
import XCTest

private func stock(_ shot: TribeSnapshot, _ typeId: String) -> TribeStock? {
    shot.stocks.first { $0.id == typeId }
}

/// 選單上這個標籤有哪幾列（第幾棟；0 是小東西）。
private func tiers(_ shot: TribeSnapshot, _ typeId: String) -> [Int] {
    shot.offers.filter { $0.typeId == typeId }.map(\.tier)
}

/// 倉庫：每個標籤一種物資、餘額＝累計－已花、紀錄變少與標籤刪掉時怎麼辦。
final class TribeStockTests: XCTestCase {
    private func custom(_ typeId: String, _ name: String) -> TagType {
        TagType(id: typeId, name: name, len: 30, color: .blue)
    }

    func test預設五個標籤各一種物資自訂標籤是陶土() {
        var state = Store.blank()
        state.settings.types.append(custom("c1", "畫畫"))
        let goods = TribeSample.shot(state).stocks.map(\.goods)
        XCTAssertEqual(goods, [.grain, .stone, .pigment, .wood, .hide, .clay])
        let names = goods.map { WordsTribe.goodsName($0) }
        XCTAssertEqual(names, ["穀子", "石頭", "顏料", "木頭", "獸皮", "陶土"])
        let smalls = TribeSample.shot(state).stocks.map { WordsTribe.smallName($0.god) }
        XCTAssertEqual(smalls, ["麥田", "石堆", "圖騰", "柴堆", "皮帳", "陶罐"])
        XCTAssertEqual(WordsTribe.thingName(.forge, tier: 0), "石堆")
        XCTAssertEqual(WordsTribe.thingName(.forge, tier: 2), "窯")
        XCTAssertEqual(WordsTribe.thingName(.forge, tier: 6), "")
    }

    func test兩個自訂標籤各自一份餘額() {
        var state = TribeSample.have(["c1": 100, "c2": 80])
        state.settings.types += [custom("c1", "畫畫"), custom("c2", "寫字")]
        let shot = TribeSample.shot(state, plots: [0: TribeSample.plot("c1", tier: 0)])
        XCTAssertEqual(stock(shot, "c1")?.goods, .clay)
        XCTAssertEqual(stock(shot, "c2")?.goods, .clay)
        XCTAssertEqual(stock(shot, "c1")?.balance, 50)
        XCTAssertEqual(stock(shot, "c2")?.balance, 80)
    }

    func test餘額是累計減已花而且累計照每日上限() {
        // 一天 700 分：前 360 全額、到 600 減半、之後不給
        let state = TribeSample.oneDay([November.bean(3, 0, 0, len: 700)])
        XCTAssertEqual(Tribe.earned(state)["t1"], 480)
        let shot = TribeSample.shot(state, plots: [0: TribeSample.plot("t1", tier: 1)])
        XCTAssertEqual(stock(shot, "t1")?.earned, 480)
        XCTAssertEqual(stock(shot, "t1")?.spent, 100)
        XCTAssertEqual(stock(shot, "t1")?.balance, 380)
        // 在蓋的也算已花
        let site = [0: TribeSample.plot("t1", tier: 1, paid: 60)]
        XCTAssertEqual(stock(TribeSample.shot(state, plots: site), "t1")?.balance, 420)
    }

    func test作廢的不給物資() {
        var state = Store.blank()
        state.days[Sample.key(3)] = DayRecord(beans: [], voids: [Sample.voided(3, 9, minute: 20)])
        let shot = TribeSample.shot(state)
        XCTAssertEqual(shot.stocks.map(\.earned), [0, 0, 0, 0, 0])
        XCTAssertFalse(shot.hasFire)
    }

    func test紀錄變少時餘額是零蓋好的不動拆掉也不會多退() throws {
        // 已花 100＋100，累計只剩 100
        let state = TribeSample.have(["t2": 100])
        let plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2, paid: 100),
        ]
        let shot = TribeSample.shot(state, plots: plots)
        XCTAssertEqual(stock(shot, "t2")?.balance, 0)
        XCTAssertEqual(TribeSample.built(shot.plots[0])?.isDone, true)
        XCTAssertEqual(TribeSample.built(shot.plots[1])?.canGive, 0)
        let fail = TribeLand.give(at: 1, plots: plots, snapshot: shot, now: TribeSample.now)
        XCTAssertThrowsError(try fail.get()) { XCTAssertEqual($0 as? TribeFail, .nothingToGive) }
        // 兩塊都拆掉：餘額是 max(0, 100 - 0)，不是 200
        let first = try TribeLand.clear(at: 1, plots: plots, snapshot: shot).get()
        XCTAssertEqual(first.done.moved, 100)
        let middle = TribeSample.shot(state, plots: first.plots)
        XCTAssertEqual(stock(middle, "t2")?.balance, 0)
        let second = try TribeLand.clear(at: 0, plots: first.plots, snapshot: middle).get()
        XCTAssertEqual(second.done.moved, 100)
        XCTAssertEqual(stock(TribeSample.shot(state, plots: second.plots), "t2")?.balance, 100)
    }

    func test刪掉的標籤不列它蓋的還在() throws {
        var state = TribeSample.have(["t5": 400])
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        let plots = [
            0: TribeSample.plot("t5", tier: 1),
            1: TribeSample.plot("t5", tier: 2, paid: 10),
        ]
        let shot = TribeSample.shot(state, plots: plots)
        XCTAssertEqual(shot.stocks.map(\.id), ["t1", "t2", "t3", "t4"])
        XCTAssertTrue(tiers(shot, "t5").isEmpty)
        let house = try XCTUnwrap(TribeSample.built(shot.plots[0]))
        XCTAssertEqual(house.tagName, "運動")
        XCTAssertEqual(house.god, .strength)
        XCTAssertEqual(house.color, gone.color)
        XCTAssertEqual(TribeSample.built(shot.plots[1])?.canGive, 0)
        // 可以拆：先拆後面那一棟
        let cleared = try TribeLand.clear(at: 1, plots: plots, snapshot: shot).get()
        XCTAssertEqual(cleared.done.moved, 10)
    }
}

/// 地塊：每個時代開幾排、每塊地現在怎樣、空地能蓋什麼、幾個村民。
final class TribeLandTests: XCTestCase {
    func test每個時代開幾排沒開的空地要等那個時代() {
        let stone = TribeSample.shot(Store.blank())
        XCTAssertEqual(stone.openRows, 2)
        XCTAssertEqual(stone.plots.count, TribeRule.plotCount)
        XCTAssertEqual(stone.plots[11], .empty)
        XCTAssertEqual(stone.plots[12], .locked(.farming))
        XCTAssertEqual(stone.plots[18], .locked(.bronze))
        let farming = TribeSample.shot(TribeSample.daily(4, len: 300))
        XCTAssertEqual(farming.openRows, 3)
        XCTAssertEqual(farming.plots[17], .empty)
        XCTAssertEqual(farming.plots[18], .locked(.bronze))
        let bronze = TribeSample.shot(TribeSample.daily(16, len: 300))
        XCTAssertEqual(bronze.openRows, 4)
        XCTAssertEqual(bronze.plots[23], .empty)
        XCTAssertEqual(bronze.plots[24], .locked(.iron))
        XCTAssertEqual(bronze.plots[30], .locked(.city))
        let opening = [0, 1, 2, 3, 4, 5, 9].map { TribeRule.eraOpening(row: $0) }
        XCTAssertEqual(opening, [.stone, .stone, .farming, .bronze, .iron, .city, .city])
    }

    func test沒開的排上有東西照樣畫() {
        let plots = [
            13: TribeSample.plot("t1", tier: 1, paid: 10),
            20: TribeSample.plot("t1", tier: 0),
        ]
        let shot = TribeSample.shot(Store.blank(), plots: plots)
        XCTAssertEqual(TribeSample.built(shot.plots[13])?.isDone, false)
        XCTAssertEqual(TribeSample.built(shot.plots[20])?.isDone, true)
        XCTAssertEqual(TribeSample.built(shot.plots[20])?.share, 1)
        XCTAssertEqual(shot.plots[14], .locked(.farming))
    }

    func test村民數只算蓋好的() {
        let counts = [0, 1, 2, 3, 20].map { count in
            TribeRule.people(built: Array(repeating: 0, count: count))
        }
        XCTAssertEqual(counts, [1, 1, 2, 2, 11])
        // 大房子第幾棟就帶幾個人來，跟小東西分開算
        XCTAssertEqual(TribeRule.people(built: [1]), 2)
        XCTAssertEqual(TribeRule.people(built: [1, 0]), 2)
        XCTAssertEqual(TribeRule.people(built: [1, 0, 0, 2]), 5)
        XCTAssertEqual(TribeRule.people(built: [1, 2, 3, 4, 5]), 16)
        var plots = [
            0: TribeSample.plot("t1", tier: 0),
            1: TribeSample.plot("t2", tier: 1, paid: 10),
        ]
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 1)
        plots[2] = TribeSample.plot("t1", tier: 0)
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 2)
        XCTAssertEqual(TribeLand.people(plots), 2)
        // 畫面上的村民：蓋好的每兩樣多一個，大房子與小東西一樣算（七樣是 1 + 3）；
        // 真的人數照舊是第幾棟帶幾個人，只剩沒掛的地圖在用
        for tier in 1 ... 5 {
            plots[tier + 5] = TribeSample.plot("t3", tier: tier)
        }
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 4)
        XCTAssertEqual(TribeLand.people(plots), 17)
        // 畫面最多畫八個：十七樣是 1 + 8，夾住
        for index in 11 ... 20 {
            plots[index] = TribeSample.plot("t1", tier: 0)
        }
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, TribeRule.folkMax)
        XCTAssertEqual(TribeRule.folkMax, 8)
    }

    func test空地選單新的線出第一棟與小東西有工地或五棟都好只出小東西() {
        let state = TribeSample.have(["t2": 10])
        let fresh = TribeSample.shot(state)
        XCTAssertEqual(fresh.offers.prefix(4).map(\.id), ["t1-1", "t1-0", "t2-1", "t2-0"])
        XCTAssertEqual(fresh.offers.count, 10)
        XCTAssertEqual(fresh.offers.filter { $0.tier > 0 }.map(\.cost), [100, 100, 100, 100, 100])
        // 第一棟開局就會蓋
        XCTAssertTrue(fresh.offers.allSatisfy { $0.gate == nil })
        let site = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 1, paid: 10)])
        XCTAssertEqual(tiers(site, "t2"), [0])
        XCTAssertEqual(tiers(site, "t1"), [1, 0])
        let one = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 1)])
        XCTAssertEqual(tiers(one, "t2"), [2, 0])
        // 第二棟照樣列、價錢照寫，但要先到樹上學那一顆才動得了工
        let second = one.offers.first { $0.id == "t2-2" }
        XCTAssertEqual(second?.cost, 300)
        XCTAssertEqual(second?.gate, TreeNode(typeId: "t2", branch: .learn, row: 1))
        XCTAssertEqual(second?.canStart, false)
        let all = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2),
            2: TribeSample.plot("t2", tier: 3),
            3: TribeSample.plot("t2", tier: 4),
            4: TribeSample.plot("t2", tier: 5),
        ]
        XCTAssertEqual(tiers(TribeSample.shot(state, plots: all), "t2"), [0])
        // 小東西不擋大房子
        let small = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 0)])
        XCTAssertEqual(tiers(small, "t2"), [1, 0])
    }

    func test大房子有一份就能動工小東西要付滿() {
        func canStart(_ amount: Int) -> [Bool] {
            let shot = TribeSample.shot(TribeSample.have(["t2": amount]))
            return shot.offers.filter { $0.typeId == "t2" }.map(\.canStart)
        }
        XCTAssertEqual(canStart(0), [false, false])
        XCTAssertEqual(canStart(1), [true, false])
        XCTAssertEqual(canStart(49), [true, false])
        XCTAssertEqual(canStart(50), [true, true])
    }

    func test後面還有一棟時前面那棟要先等() {
        let state = TribeSample.have(["t2": 500])
        var plots = [
            0: TribeSample.plot("t2", tier: 1),
            1: TribeSample.plot("t2", tier: 2, paid: 200),
            2: TribeSample.plot("t2", tier: 0),
        ]
        let both = TribeSample.shot(state, plots: plots)
        XCTAssertEqual(TribeSample.built(both.plots[0])?.laterFirst, true)
        XCTAssertEqual(TribeSample.built(both.plots[1])?.laterFirst, false)
        XCTAssertEqual(TribeSample.built(both.plots[2])?.laterFirst, false)
        plots[1] = nil
        let alone = TribeSample.shot(state, plots: plots)
        XCTAssertEqual(TribeSample.built(alone.plots[0])?.laterFirst, false)
    }

    func test取整數不會當掉() {
        XCTAssertEqual(TribeRule.whole(.nan), 0)
        XCTAssertEqual(TribeRule.whole(-3), 0)
        XCTAssertEqual(TribeRule.whole(-.infinity), 0)
        XCTAssertEqual(TribeRule.whole(1e300), Int(TribeRule.goodsMax))
        XCTAssertEqual(TribeRule.whole(.infinity), Int(TribeRule.goodsMax))
        XCTAssertEqual(TribeRule.whole(360.5), 360)
        XCTAssertEqual(TribeRule.whole(0.99), 0)
        XCTAssertEqual([-1, 0, 1, 3, 6].map { TribeRule.cost(tier: $0) }, [nil, 50, 100, 600, nil])
    }

    func test沒有番茄沒有火一個村民三十六塊地() {
        let shot = TribeSample.shot(Store.blank())
        XCTAssertFalse(shot.hasFire)
        XCTAssertEqual(shot.folk, 1)
        XCTAssertEqual(shot.plots.count, 36)
        XCTAssertNil(shot.lastGain)
        XCTAssertEqual(shot.stocks.map(\.balance), [0, 0, 0, 0, 0])
        XCTAssertTrue(TribeSample.shot(TribeSample.have(["t1": 1])).hasFire)
    }
}
