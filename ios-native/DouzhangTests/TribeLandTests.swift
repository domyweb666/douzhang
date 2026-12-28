@testable import Douzhang
import XCTest

private func stock(_ shot: TribeSnapshot, _ typeId: String) -> TribeStock? {
    shot.stock(typeId)
}

/// 選單上這位神有哪幾列（第幾棟；0 是小東西）。
private func tiers(_ shot: TribeSnapshot, _ god: TribeGod) -> [Int] {
    shot.offers.filter { $0.god == god }.map(\.tier)
}

/// 倉庫：六種物資各一份、餘額＝累計－已花、紀錄變少與標籤刪掉時怎麼辦。
final class TribeStockTests: XCTestCase {
    private func custom(_ typeId: String, _ name: String) -> TagType {
        TagType(id: typeId, name: name, len: 30, color: .blue)
    }

    func test固定六種物資有沒有自訂標籤都一樣() {
        let state = Store.blank()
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

    func test兩個自訂標籤都是陶土併成一份() {
        var state = TribeSample.have(["c1": 100, "c2": 80])
        state.settings.types += [custom("c1", "畫畫"), custom("c2", "寫字")]
        let shot = TribeSample.shot(state, plots: [0: TribeSample.plot("c1", tier: 0)])
        XCTAssertEqual(shot.stocks.count, 6)
        XCTAssertEqual(stock(shot, "c1")?.goods, .clay)
        XCTAssertEqual(stock(shot, "c1")?.balance, 130)
        XCTAssertEqual(stock(shot, "c2"), stock(shot, "c1"))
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
        XCTAssertEqual(shot.stocks.map(\.earned), [0, 0, 0, 0, 0, 0])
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
        // 工地拆掉：餘額是 max(0, 100 - 100)，不是退回來的 100
        let first = try TribeLand.clear(at: 1, plots: plots, snapshot: shot).get()
        XCTAssertEqual(first.done.moved, 100)
        let middle = TribeSample.shot(state, plots: first.plots)
        XCTAssertEqual(stock(middle, "t2")?.balance, 0)
        XCTAssertEqual(TribeSample.built(middle.plots[0])?.isDone, true)
    }

    func test刪掉的標籤賺的與蓋的都還在() throws {
        var state = TribeSample.have(["t5": 400])
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        let plots = [
            0: TribeSample.plot("t5", tier: 1),
            1: TribeSample.plot("t5", tier: 2, paid: 10),
        ]
        let shot = TribeSample.shot(state, plots: plots)
        XCTAssertEqual(shot.stocks.count, 6)
        XCTAssertEqual(stock(shot, "t5")?.balance, 290)
        XCTAssertEqual(stock(shot, "t5")?.tagName, "運動")
        let house = try XCTUnwrap(TribeSample.built(shot.plots[0]))
        XCTAssertEqual(house.tagName, "運動")
        XCTAssertEqual(house.god, .strength)
        XCTAssertEqual(house.color, gone.color)
        // 工地可以繼續送，也可以不蓋了
        XCTAssertEqual(TribeSample.built(shot.plots[1])?.canGive, 290)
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
        var plots = [
            0: TribeSample.plot("t1", tier: 0),
            1: TribeSample.plot("t2", tier: 1, paid: 10),
        ]
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 1)
        plots[2] = TribeSample.plot("t1", tier: 0)
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 2)
        // 畫面上的村民：蓋好的每兩樣多一個，大房子與小東西一樣算（七樣是 1 + 3）
        for tier in 1 ... 5 {
            plots[tier + 5] = TribeSample.plot("t3", tier: tier)
        }
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, 4)
        // 畫面最多畫八個：十七樣是 1 + 8，夾住
        for index in 11 ... 20 {
            plots[index] = TribeSample.plot("t1", tier: 0)
        }
        XCTAssertEqual(TribeSample.shot(Store.blank(), plots: plots).folk, TribeRule.folkMax)
        XCTAssertEqual(TribeRule.folkMax, 8)
    }

    func test空地選單先列蓋得起的再列下一樣小東西在最後() {
        let state = TribeSample.have(["t2": 10])
        let fresh = TribeSample.shot(state)
        // 石頭有 10：鍛造那棟差 90，跟智慧那棟一樣少，照表的順序是它
        XCTAssertEqual(fresh.offers.prefix(6).map(\.id), [
            "forge:1", "earth:1", "wisdom:1", "stars:1", "strength:1", "nameless:1",
        ])
        XCTAssertEqual(fresh.offers.suffix(6).map(\.id), [
            "earth:0", "forge:0", "wisdom:0", "stars:0", "strength:0", "nameless:0",
        ])
        XCTAssertEqual(fresh.offers.count, 12)
        XCTAssertTrue(fresh.offers.prefix(6).allSatisfy { $0.cost == 100 })
        XCTAssertTrue(fresh.offers.allSatisfy { $0.gate == nil && !$0.canStart })
        let rich = TribeSample.shot(TribeSample.have(["t3": 40, "t4": 60]))
        XCTAssertEqual(rich.offers.first?.id, "stars:1")
    }

    func test有工地與蓋好的不列第一棟蓋好小東西便宜() {
        let state = TribeSample.have(["t2": 10])
        let site = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 1, paid: 10)])
        XCTAssertEqual(tiers(site, .forge), [0])
        XCTAssertEqual(tiers(site, .earth), [1, 0])
        XCTAssertEqual(site.offer("forge:0")?.cost, 50)
        let one = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 1)])
        XCTAssertEqual(tiers(one, .forge), [0])
        XCTAssertEqual(one.offer("forge:0")?.cost, 30)
        XCTAssertEqual(one.offer("earth:0")?.cost, 50)
        var all: [Int: TribePlot] = [:]
        for tier in 1 ... 5 {
            all[tier] = TribeSample.plot("t2", tier: tier)
        }
        XCTAssertEqual(tiers(TribeSample.shot(state, plots: all), .forge), [0])
        // 小東西不擋大房子
        let small = TribeSample.shot(state, plots: [0: TribeSample.plot("t2", tier: 0)])
        XCTAssertEqual(tiers(small, .forge), [1, 0])
    }

    func test大房子兩種都夠才蓋得成小東西要付滿() {
        func canStart(_ stone: Int, _ wood: Int) -> [Bool] {
            let shot = TribeSample.shot(TribeSample.have(["t2": stone, "t4": wood]))
            return ["forge:1", "forge:0"].map { shot.offer($0)?.canStart == true }
        }
        XCTAssertEqual(canStart(49, 0), [false, false])
        XCTAssertEqual(canStart(50, 0), [false, true])
        XCTAssertEqual(canStart(500, 0), [false, true])
        XCTAssertEqual(canStart(60, 39), [false, true])
        XCTAssertEqual(canStart(60, 40), [true, true])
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
        XCTAssertEqual(shot.stocks.map(\.balance), [0, 0, 0, 0, 0, 0])
        XCTAssertTrue(TribeSample.shot(TribeSample.have(["t1": 1])).hasFire)
    }
}
