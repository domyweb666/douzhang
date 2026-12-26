@testable import Douzhang
import XCTest

private let art = Tokens.Kneel.self

/// +N 往下掉、碎成一包一包物資落地、數字跟著加、光。
final class PixelDropTests: XCTestCase {
    func test幾份疊幾包() {
        let counts = [-1, 0, 1, 14, 15, 25, 50, 60, 500].map { PixelDrop.seats($0).count }
        XCTAssertEqual(counts, [0, 0, 1, 1, 2, 3, 5, 6, 6])
        for (index, pile) in art.piles.enumerated() {
            XCTAssertEqual(pile.count, index + 1)
        }
    }

    func test數字只會變大最後一包落地時剛好等於總數() {
        for amount in [1, 7, 25, 33, 50, 61, 500] {
            for tapped in [true, false] {
                let plan = PixelKneelPlan(KneelSample.cue(folk: 3, amount: amount, tapped: tapped))
                XCTAssertEqual(plan.got(at: 0), 0)
                var before = 0
                for past in KneelSample.ticks(to: plan.drop.full, from: 0) {
                    let now = plan.got(at: past)
                    XCTAssertGreaterThanOrEqual(now, before)
                    XCTAssertLessThanOrEqual(now, amount)
                    before = now
                }
                XCTAssertLessThan(plan.got(at: plan.drop.full - 0.001), amount)
                XCTAssertEqual(plan.got(at: plan.drop.full), amount)
                XCTAssertEqual(plan.got(at: 100), amount)
            }
        }
    }

    func test每一包落地數字跳一格第一包落地才震() throws {
        let plan = PixelKneelPlan(KneelSample.cue(folk: 1))
        for parcel in plan.drop.parcels {
            XCTAssertTrue(plan.drop.hops(at: parcel.lands))
        }
        XCTAssertFalse(plan.drop.hops(at: plan.drop.full + art.hopTime))
        let first = try XCTUnwrap(plan.firstLand)
        XCTAssertEqual(first, plan.drop.parcels.map(\.lands).min())
        XCTAssertEqual(plan.drop.shake(at: first + 0.01), art.shakeDown)
        XCTAssertEqual(plan.drop.shake(at: first - 0.01), 0)
        XCTAssertEqual(plan.drop.shake(at: first + art.shakeTime + 0.001), 0)
    }

    func test加號數字一路往下不跳到碎開的地方() throws {
        for tapped in [true, false] {
            let drop = PixelDrop(KneelSample.cue(folk: 1, tapped: tapped).safe)
            var before = try XCTUnwrap(drop.token(at: 0)).row
            XCTAssertEqual(before, 98, accuracy: 1e-9)
            for past in KneelSample.ticks(to: drop.burst - 0.0001, from: 0) {
                let row = try XCTUnwrap(drop.token(at: past)).row
                // 最快的時候一格 1/60 秒走不到 8 格，中間沒有跳
                XCTAssertLessThan(abs(row - before), 8, "\(past)")
                before = row
            }
            let last = try XCTUnwrap(drop.token(at: drop.burst - 1e-9)).row
            XCTAssertEqual(last, drop.split, accuracy: 0.01)
            XCTAssertNil(drop.token(at: drop.burst))
        }
    }

    func test小包從碎開的地方掉下來壓扁再跳進地窖() {
        let plan = PixelKneelPlan(KneelSample.cue(folk: 3))
        XCTAssertEqual(plan.parcels(at: plan.drop.burst - 0.001), [])
        for (index, parcel) in plan.drop.parcels.enumerated() {
            let spot = { (past: Double) in plan.parcels(at: past).first { $0.index == index } }
            XCTAssertEqual(spot(parcel.leaves)?.foot ?? 0, plan.drop.split, accuracy: 0.01)
            XCTAssertEqual(spot(parcel.lands - 1e-9)?.foot ?? 0, parcel.foot, accuracy: 0.01)
            XCTAssertEqual(spot(parcel.lands + 0.01)?.squash, 1)
            XCTAssertEqual(spot(plan.begins + 1)?.squash, 0)
            XCTAssertEqual(spot(plan.begins + 1)?.foot, parcel.foot)
            let gone = plan.stores(index) + art.storeTime
            XCTAssertEqual(spot(gone - 1e-9)?.foot ?? 0, 272 + art.storeSink, accuracy: 0.01)
            XCTAssertNil(spot(gone + 1e-9))
            XCTAssertTrue(plan.dips(at: gone + 0.01))
        }
    }

    func test沒有物資時淡掉不落下數字不加() {
        let plan = PixelKneelPlan(KneelSample.cue(folk: 3, amount: 0))
        XCTAssertNil(plan.firstLand)
        XCTAssertEqual(plan.drop.token(at: 0.1)?.fade ?? 0, 0.5, accuracy: 0.001)
        XCTAssertNil(plan.drop.token(at: art.fadeTime))
        for past in KneelSample.ticks(to: plan.ends) {
            XCTAssertEqual(plan.parcels(at: past), [])
            XCTAssertEqual(plan.got(at: past), 0)
            XCTAssertEqual(plan.drop.shake(at: past), 0)
            XCTAssertFalse(plan.dips(at: past))
        }
    }

    func test光在零到一之間額頭貼地時最亮演完就沒了() {
        for amount in [0, 50] {
            let plan = PixelKneelPlan(KneelSample.cue(folk: 3, amount: amount))
            for past in KneelSample.ticks(to: plan.ends) {
                XCTAssertTrue((0 ... 1).contains(plan.light(at: past)), "\(past)")
            }
            XCTAssertEqual(plan.light(at: 0), 0)
            XCTAssertGreaterThan(
                plan.light(at: plan.lastDown + 0.1), plan.light(at: plan.lastDown - 0.1)
            )
            XCTAssertEqual(plan.light(at: plan.rises + art.lightOut), 0)
        }
    }

    func test放手的地方太低或場景太矮也落得了地() {
        for from in [0.0, 200, 272, 9999] {
            for rows in [40, 120, 272, 440] {
                var cue = KneelSample.cue(folk: 1)
                cue.from = from
                cue.rows = rows
                let drop = PixelDrop(cue.safe)
                XCTAssertTrue(drop.full.isFinite)
                XCTAssertGreaterThanOrEqual(drop.burst, 0)
                for parcel in drop.parcels {
                    XCTAssertGreaterThanOrEqual(parcel.lands, parcel.leaves)
                    XCTAssertGreaterThanOrEqual(parcel.foot, drop.split)
                }
            }
        }
    }
}
