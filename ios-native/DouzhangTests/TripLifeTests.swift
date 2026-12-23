@testable import Douzhang
import XCTest

/// 一整局：兩本小本子一起用，走一趟、湊東西、花物資都走畫面那條路。
@MainActor
private final class TripTown {
    private let trips = TripBook(folder: nil)
    private let tribe = TribeBook(folder: nil, defaults: nil)
    private var state = Store.blank()
    private var dice: TripDice
    private var time = Moment.local(2026, 9, 1, 8)
    private var count = 0
    private(set) var shot: TripSnapshot

    init(seed: UInt32) {
        dice = TripDice(seed: UInt64(seed))
        let sheet = TripSheet(land: LandSeed(seed: seed, time: 0))
        shot = Trip.snapshot(Store.blank(), sheet: sheet, plots: [:], draft: seed, now: 0)
        trips.take([sheet])
    }

    private var stocks: [TribeStock] {
        TribeLand.stocks(state, plots: tribe.plots, trip: shot)
    }

    /// 餘額會夾在 0 以上，所以要看沒夾過的。
    var isOverspent: Bool {
        stocks.contains { $0.earned < $0.spent }
    }

    private func refresh() {
        shot = Trip.snapshot(
            state,
            sheet: trips.sheet,
            plots: tribe.plots,
            draft: trips.draft,
            target: trips.target,
            now: time
        )
    }

    /// 走一趟再休息，回這一次有沒有新的事：發現、湊成、蓋好、客人的東西。
    func turn(_ minutes: Double) -> Bool {
        let before = shot
        walk(minutes)
        answer()
        mix()
        let crafts = shot.crafts
        let camps = shot.camps.values.reduce(0, +)
        spend()
        return shot.found.count > before.found.count
            || shot.made.count > before.made.count
            || shot.goodies.count > before.goodies.count
            || shot.crafts != crafts
            || shot.camps.values.reduce(0, +) > camps
    }

    /// 三小時一顆，五個標籤輪流。
    private func walk(_ minutes: Double) {
        count += 1
        time += 3 * 60 * Moment.minute
        let typeId = "t\(count % 5 + 1)"
        // 一半的時候會為了客人的東西改方向
        trips.aim(dice.pick([true, false]) ? shot.news.keys.min { $0.isBefore($1) } : nil)
        let run = FocusRun(
            typeId: typeId,
            len: minutes,
            startedAt: time,
            endAt: time + minutes * Moment.minute,
            id: "r\(10000 + count)"
        )
        trips.depart(run, state: state, plots: tribe.plots, using: &dice)
        time = run.endAt
        var bean = SyncSample.bean(run.id, at: time)
        bean.typeId = typeId
        bean.len = minutes
        state.days[Store.dayKey(time), default: DayRecord()].beans.append(bean)
        refresh()
    }

    private func answer() {
        guard let ask = shot.ask else { return }
        trips.answer(ask, pick: dice.pick([0, 1]), now: time)
        refresh()
    }

    private func mix() {
        while trips.triesLeft(shot) > 0, let recipe = MixRule.hint(shot) {
            guard trips.mix(recipe.first, recipe.second, shot: shot, now: time) != nil else {
                return XCTFail("提示的湊不成")
            }
            refresh()
        }
    }

    /// 客人先招待，再來是蓋得起的隨便挑一樣，想到的都蓋了才換乾糧。
    private func spend() {
        for guest in shot.guests {
            buy(.guest(guest.number))
        }
        while build() || raise() {}
        let offers = TribeLand.craftOffers(shot.made, stocks: stocks, plots: tribe.plots)
        if offers.isEmpty {
            buy(.food)
        }
    }

    private func build() -> Bool {
        let offers = TribeLand.craftOffers(shot.made, stocks: stocks, plots: tribe.plots)
        guard let offer = offers.first(where: { $0.need == 0 }),
              let index = (0 ..< TribeRule.plotCount).first(where: { tribe.plots[$0] == nil })
        else {
            return false
        }
        let made = tribe.build(offer.kind, at: index, state: state, trip: shot, now: time)
        refresh()
        guard case .success = made else {
            // 地還沒開夠
            return false
        }
        return true
    }

    private func raise() -> Bool {
        let spots = shot.camps.filter { $0.value < 2 }.keys.sorted { $0.isBefore($1) }
        guard !spots.isEmpty else { return false }
        return buy(.camp(dice.pick(spots)))
    }

    @discardableResult
    private func buy(_ want: TripWant) -> Bool {
        let bought = trips.buy(want, shot: shot, stocks: stocks, now: time)
        guard bought != nil else { return false }
        refresh()
        return true
    }
}

/// 自動玩到第 200 趟。兩百局用原型的 sim.mjs 跑過，這裡留幾局擋程式跟原型走岔。
@MainActor
final class TripLifeTests: XCTestCase {
    private let trips = 200

    /// 第 60 趟之後，每 10 趟有幾次新的事。
    private func play(_ seed: UInt32, minutes: Double) -> [Int] {
        let town = TripTown(seed: seed)
        var fresh = Array(repeating: 0, count: trips / 10)
        var dry = 0
        for index in 0 ..< trips {
            let before = town.shot
            let isNew = town.turn(minutes)
            fresh[index / 10] += isNew ? 1 : 0
            let isLoose = TripRule.loose.contains { before.found[$0] == nil }
            dry = town.shot.found.count > before.found.count ? 0 : dry + 1
            XCTAssertTrue(!isLoose || dry <= TripRule.dryMax, "\(seed) 第 \(index + 1) 趟")
            XCTAssertFalse(town.isOverspent, "\(seed) 第 \(index + 1) 趟")
            XCTAssertEqual(town.shot.trips, index + 1)
        }
        XCTAssertEqual(town.shot.found.count, TripFind.all.count, "\(seed)")
        XCTAssertEqual(town.shot.made.count, MixKind.allCases.count, "\(seed)")
        XCTAssertFalse(town.shot.crafts.isEmpty, "\(seed)")
        XCTAssertGreaterThan(town.shot.goodies.count, GuestRule.count, "\(seed)")
        return Array(fresh.dropFirst(6))
    }

    func test玩到兩百趟一直有新的事() {
        let games = [play(1, minutes: 25), play(2, minutes: 25), play(3, minutes: 50)]
        for index in games[0].indices {
            let middle = games.map { $0[index] }.sorted()[1]
            XCTAssertGreaterThanOrEqual(middle, 1, "第 \(60 + index * 10) 趟起")
        }
    }
}
