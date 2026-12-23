@testable import Douzhang
import XCTest

/// 湊東西的規則：配方不重複、都湊得出來、提示只講湊得成的、沒湊成的句子固定。
final class MixRuleTests: XCTestCase {
    private let nest = TripItem.find(TripFind(place: .forest, number: 5))
    private let berry = TripItem.find(TripFind(place: .river, number: 1))
    private let frog = TripItem.find(TripFind(place: .river, number: 5))
    private let dog = TripItem.find(TripFind(place: .forest, number: 1))

    private var raw: [TripItem] {
        [.fire, .keep(.blade), .keep(.jar)] + TripFind.all.map { TripItem.find($0) }
    }

    func test二十八個配方都湊得出來沒有重複() {
        XCTAssertEqual(MixRule.all.map(\.made), MixKind.allCases)
        XCTAssertEqual(MixRule.all.count, 28)
        let pairs = MixRule.all.map { MixRule.pair($0.first, $0.second) }
        XCTAssertEqual(Set(pairs).count, pairs.count)
        let mixes = Dictionary(uniqueKeysWithValues: MixKind.allCases.map { ($0.rawValue, 1.0) })
        XCTAssertEqual(MixRule.made(mixes, from: raw).count, 28)
        // 每一樣發現都用得到
        for find in TripFind.all {
            XCTAssertFalse(MixRule.isSpent(.find(find), made: []), find.id)
        }
    }

    func test名字不重複也不跟部落裡的東西撞() {
        let mixed = MixKind.allCases.map { WordsMix.name($0) }
        let items = (raw + TripKeep.allCases.map { TripItem.keep($0) }).map { WordsTrip.name($0) }
        let gods = TribeGod.allCases.flatMap { god in
            WordsTribe.buildings(god) + [WordsTribe.smallName(god)]
        }
        let spirits = TribeSpiritKind.allCases.flatMap { kind in
            [WordsTribe.spiritName(kind), WordsTribe.ritualName(kind)]
        }
        XCTAssertFalse(mixed.contains(""))
        XCTAssertEqual(Set(mixed).count, mixed.count)
        XCTAssertTrue(Set(mixed).isDisjoint(with: items + gods + spirits))
    }

    func test不分先後() {
        XCTAssertEqual(MixRule.recipe(berry, .fire)?.made, .jam)
        XCTAssertEqual(MixRule.recipe(.fire, berry)?.made, .jam)
        XCTAssertNil(MixRule.recipe(berry, nest))
        XCTAssertNil(MixRule.recipe(berry, berry))
        XCTAssertEqual(MixRule.pair(berry, .fire), "fire+river-1")
        XCTAssertEqual(MixRule.pair(.fire, berry), "fire+river-1")
    }

    func test材料不在就藏起來湊出來的可以再當材料() {
        let mixes = ["jam": 5.0, "basket": 6, "later": 7]
        XCTAssertEqual(MixRule.made(mixes, from: [.fire, berry, dog]), [.jam: 5, .basket: 6])
        XCTAssertEqual(MixRule.made(mixes, from: [.fire, berry]), [.jam: 5])
        XCTAssertTrue(MixRule.made(mixes, from: [.fire, dog]).isEmpty)
        XCTAssertTrue(MixRule.made([:], from: raw).isEmpty)
    }

    func test提示只講湊得成的剛到手的優先() {
        var trail = TripTrail()
        XCTAssertNil(MixRule.hint(trail.shot))
        trail.keep(25, "0,-1|river-1|")
        XCTAssertEqual(MixRule.hint(trail.shot)?.made, .jam)
        trail.keep(25, "1,-1|forest-5|")
        XCTAssertEqual(MixRule.hint(trail.shot)?.made, .chick)
        trail.sheet.mixes = ["chick": trail.time]
        XCTAssertEqual(MixRule.hint(trail.shot)?.made, .jam)
        trail.sheet.mixes["jam"] = trail.time
        XCTAssertNil(MixRule.hint(trail.shot))
    }

    func test用完了() {
        XCTAssertFalse(MixRule.isSpent(berry, made: []))
        XCTAssertTrue(MixRule.isSpent(berry, made: [.jam]))
        XCTAssertFalse(MixRule.isSpent(.fire, made: [.jam]))
        XCTAssertTrue(MixRule.isSpent(.keep(.feather), made: []))
    }

    func test沒湊成的句子同一對固定() {
        let pairs: [(items: [TripItem], kind: MixFlop)] = [
            ([frog, dog], .alive),
            ([frog, .fire], .fire),
            ([.keep(.blade), nest], .blade),
            ([.keep(.jar), nest], .jar),
            ([.fire, .keep(.jar)], .any),
            ([nest, frog], .any),
            ([.keep(.feather), .keep(.cane)], .any),
        ]
        for (items, kind) in pairs {
            let (one, two) = (items[0], items[1])
            XCTAssertEqual(MixRule.flop(one, two).kind, kind)
            XCTAssertEqual(MixRule.flop(two, one).kind, kind)
            XCTAssertEqual(MixRule.flop(one, two).turn, MixRule.flop(two, one).turn)
            XCTAssertGreaterThanOrEqual(MixRule.flop(one, two).turn, 0)
        }
    }

    func test本事照湊出來的算() {
        let gear = LandGear(made: Set(MixKind.allCases))
        XCTAssertTrue(gear.wheel)
        XCTAssertTrue(gear.boat)
        XCTAssertEqual(gear.sight, 3)
        XCTAssertEqual(gear.folk, 3)
        XCTAssertEqual(gear.reveals, Set(TripPlace.allCases))
        XCTAssertEqual(LandGear(hints: [.river]).reveals, [.river])
        XCTAssertEqual(LandGear(), LandGear(made: [.jam]))
    }
}
