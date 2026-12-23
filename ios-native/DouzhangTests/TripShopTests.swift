@testable import Douzhang
import XCTest

/// 用物資換東西：扣對份數、從最多的扣、不夠就不動、拆掉退回各自的標籤。
@MainActor
final class TripShopTests: XCTestCase {
    private let now = TribeSample.now

    private func stocks(_ amounts: [String: Int], trip: TripSnapshot? = nil) -> [TribeStock] {
        TribeLand.stocks(TribeSample.have(amounts), plots: [:], trip: trip)
    }

    private func balance(_ stocks: [TribeStock], _ typeId: String) -> Int? {
        stocks.first { $0.id == typeId }?.balance
    }

    /// 有攤子、有一位客人在等、走開三格的一局，小本子裡是同一份紀錄。
    private func open() -> (trail: TripTrail, book: TripBook) {
        var trail = TripTrail()
        trail.raise([.stall, .bath])
        trail.sheet.land = LandSeed(seed: 7, time: 0)
        trail.goEast()
        let book = TripBook(folder: nil)
        book.take([trail.sheet])
        return (trail, book)
    }

    // MARK: 扣

    func test從剩最多的扣一樣多照標籤順序() {
        let have = stocks(["t1": 30, "t2": 50, "t3": 50, "t4": 10])
        XCTAssertEqual(TribePurse.pay(40, from: have), ["t2": 40])
        XCTAssertEqual(TribePurse.pay(75, from: have), ["t2": 50, "t3": 25])
        XCTAssertEqual(TribePurse.pay(140, from: have), ["t1": 30, "t2": 50, "t3": 50, "t4": 10])
        XCTAssertNil(TribePurse.pay(141, from: have))
        XCTAssertNil(TribePurse.pay(1, from: []))
    }

    func test四種花費各扣對份數() throws {
        let (trail, book) = open()
        let have = ["t1": 60, "t2": 50, "t3": 40, "t4": 45, "t5": 60]
        let wants: [(want: TripWant, key: String, cost: Int)] = [
            (.camp(.home), "camp:0,0:1", 75),
            (.guest(0), "guest:0", 80),
            (.food, "food:0", 50),
        ]
        var spent = 0
        var next = trail
        for (want, key, cost) in wants {
            let shot = next.shot
            let bought = try XCTUnwrap(
                book.buy(want, shot: shot, stocks: stocks(have, trip: shot), now: now)
            )
            XCTAssertEqual(bought.parts.values.reduce(0, +), cost)
            XCTAssertEqual(book.sheet.buys[key], bought)
            // 畫面還拿著買之前那一份：再點一下不會多扣
            XCTAssertNil(book.buy(want, shot: shot, stocks: stocks(have, trip: shot), now: now))
            spent += cost
            next.sheet = book.sheet
            let left = stocks(have, trip: next.shot)
            XCTAssertEqual(TribePurse.total(left), 255 - spent)
            XCTAssertTrue(left.allSatisfy { $0.earned >= $0.spent })
        }
        // 剩 50 份，石頭屋要 150：什麼都不動
        let before = book.sheet
        let left = stocks(have, trip: next.shot)
        XCTAssertNil(book.buy(.camp(.home), shot: next.shot, stocks: left, now: now))
        XCTAssertEqual(book.sheet, before)
    }

    func test現在不能買的不收() {
        let (trail, book) = open()
        let rich = stocks(["t1": 3000])
        let camps = [LandSpot(x: 1, y: -1), LandSpot(x: 2, y: -3)].map { TripWant.camp($0) }
        for want in camps + [.guest(1)] {
            XCTAssertNil(book.buy(want, shot: trail.shot, stocks: rich, now: now))
        }
        var plain = trail
        plain.raise([.bath])
        XCTAssertNil(book.buy(.food, shot: plain.shot, stocks: rich, now: now))
        XCTAssertTrue(book.sheet.buys.isEmpty)
    }

    func test據點兩級蓋完就沒有了一次只帶一份乾糧() {
        var trail = open().trail
        XCTAssertEqual(TripShop.quote(.camp(.home), trail.shot)?.cost, 75)
        trail.buy(.camp(.home, level: 1))
        XCTAssertEqual(TripShop.quote(.camp(.home), trail.shot)?.cost, 150)
        trail.buy(.camp(.home, level: 2))
        XCTAssertNil(TripShop.quote(.camp(.home), trail.shot))
        trail.buy(.food(0))
        XCTAssertNil(TripShop.quote(.food, trail.shot))
        trail.keep(25, "3,-1||f")
        XCTAssertEqual(TripShop.quote(.food, trail.shot)?.key, .food(1))
    }

    // MARK: 建築

    func test蓋建築跨標籤付拆掉退回各自的() throws {
        let state = TribeSample.have(["t1": 50, "t2": 40, "t3": 5])
        var trail = TripTrail()
        trail.keep(25, "0,-1|forest-5|")
        trail.sheet.mixes = ["chick": trail.time]
        let trip = trail.shot
        let tribe = TribeBook(folder: nil, defaults: nil)
        let before = Tribe.snapshot(state, plots: [:], trip: trip, now: now)
        XCTAssertEqual(before.craftOffers, [CraftOffer(kind: .coop, cost: 80, need: 0)])
        let done = try tribe.build(.coop, at: 3, state: state, trip: trip, now: now).get()
        XCTAssertEqual(done.built.craft, .coop)
        XCTAssertTrue(done.finished)
        XCTAssertEqual(tribe.plots[3]?.parts, ["t1": 50, "t2": 30])
        let after = Tribe.snapshot(state, plots: tribe.plots, trip: trip, now: now)
        XCTAssertEqual(after.stocks.map(\.balance), [0, 10, 5, 0, 0])
        XCTAssertTrue(after.craftOffers.isEmpty)
        let again = tribe.build(.coop, at: 4, state: state, trip: trip, now: now)
        XCTAssertEqual(again, .failure(.notOffered))
        let cleared = try tribe.clear(at: 3, state: state, trip: trip, now: now).get()
        XCTAssertEqual(cleared.moved, 80)
        let back = Tribe.snapshot(state, plots: tribe.plots, trip: trip, now: now)
        XCTAssertEqual(back.stocks, before.stocks)
        XCTAssertEqual(back.craftOffers, before.craftOffers)
    }

    func test物資不夠沒湊出來的蓋不了() {
        let poor = TribeSample.have(["t1": 50, "t2": 25])
        var trail = TripTrail()
        trail.keep(25, "0,-1|forest-5|")
        let tribe = TribeBook(folder: nil, defaults: nil)
        let early = tribe.build(.coop, at: 3, state: poor, trip: trail.shot, now: now)
        XCTAssertEqual(early, .failure(.notOffered))
        trail.sheet.mixes = ["chick": trail.time]
        let short = tribe.build(.coop, at: 3, state: poor, trip: trail.shot, now: now)
        XCTAssertEqual(short, .failure(.short(need: 5)))
        XCTAssertTrue(tribe.plots.isEmpty)
    }

    /// 材料後來不見了：蓋好的照留、照算，還沒蓋的從清單消失。
    func test材料不見了蓋好的照留() {
        var trail = TripTrail()
        trail.keep(25, "0,-1|forest-5|")
        trail.sheet.mixes = ["chick": trail.time]
        trail.raise([.coop])
        trail.erase(1)
        XCTAssertTrue(trail.shot.made.isEmpty)
        XCTAssertEqual(trail.shot.crafts, [.coop])
        trail.raise([])
        XCTAssertTrue(TribeLand.craftOffers(trail.shot.made, stocks: [], plots: [:]).isEmpty)
    }

    /// 五條線的房子還是只吃自己的標籤，但看得到據點花掉的。
    func test標籤的房子照舊只吃自己的() throws {
        let state = TribeSample.have(["t1": 200, "t2": 60])
        var trail = TripTrail()
        trail.sheet.buys["camp:0,0:1"] = TripBuy(parts: ["t2": 40], time: now, spot: nil)
        let tribe = TribeBook(folder: nil, defaults: nil)
        let house = TribeSample.offer("t2", tier: 1)
        let done = try tribe.start(house, at: 3, state: state, trip: trail.shot, now: now).get()
        XCTAssertEqual(done.moved, 20)
        XCTAssertNil(tribe.plots[3]?.parts)
        let left = TribeLand.stocks(state, plots: tribe.plots, trip: trail.shot)
        XCTAssertEqual(balance(left, "t1"), 200)
        XCTAssertEqual(balance(left, "t2"), 0)
    }

    func test價錢與木工棚() {
        XCTAssertEqual(CraftKind.allCases.map(\.cost), [80, 120, 150, 150, 200, 200, 300, 500, 600])
        XCTAssertEqual(CraftKind.allCases.map(\.folk), [1, 1, 1, 1, 1, 1, 3, 2, 2])
        XCTAssertEqual(CampRule.cost(level: 1, crafts: [.wood]), 60)
        XCTAssertEqual(CampRule.cost(level: 2, crafts: [.wood]), 120)
        XCTAssertNil(CampRule.cost(level: 3, crafts: []))
        // 有零頭的往上加
        XCTAssertEqual(CampRule.cut(81, crafts: [.wood]), 65)
        let costs = (0 ... 14).map { GuestRule.cost(hosted: $0, crafts: []) }
        XCTAssertEqual(Array(costs.prefix(13)), Array(stride(from: 80, through: 200, by: 10)))
        XCTAssertEqual(Array(costs.suffix(2)), [200, 200])
        XCTAssertEqual(GuestRule.cost(hosted: 0, crafts: [.wood]), 64)
        XCTAssertEqual(GuestRule.cost(hosted: 99, crafts: [.wood]), 160)
        XCTAssertEqual(GuestRule.cost(hosted: .max, crafts: []), 200)
    }
}
