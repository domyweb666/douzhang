@testable import Douzhang
import XCTest

/// 小本子管湊東西的那一半：次數、湊過沒成的、湊成的。配方對不對在規則自己的測試。
@MainActor
final class TripBookMixTests: XCTestCase {
    private let now = TripBookSample.now
    private let berry = TripItem.find(TripFind(place: .river, number: 1))
    private let guest = TripItem.find(TripFind(place: .forest, number: 2))
    private let hound = TripItem.find(TripFind(place: .forest, number: 1))
    private let north = LandSpot(x: 0, y: -1)

    /// 最後收下的是 key 那顆。固定的發現只有石門一樣，還沒走到。
    private func shot(
        _ key: String,
        end: TripEnd? = .camped(minutes: 5),
        open: [LandSpot: LandStop] = [:],
        made: [MixKind: Millis] = [:],
        isDone: Bool = false,
        went: String? = nil,
        crafts: Set<CraftKind> = []
    ) -> TripSnapshot {
        let door = LandKind.find(TripFind(place: .forest, number: 7))
        let tiles = [LandSpot(x: 0, y: -2): LandTile(bio: .forest, kind: door, roll: 0)]
        return TripSnapshot(
            map: LandMap(seed: 1, tiles: tiles),
            open: open,
            edge: [],
            signs: [:],
            trips: 1,
            stand: .home,
            target: nil,
            next: nil,
            far: nil,
            isDone: isDone,
            found: [:],
            made: made,
            items: [.fire, berry, guest, hound],
            fresh: [],
            people: 1,
            tales: [],
            ask: nil,
            last: TripLast(key: key, time: now, end: end),
            went: went,
            crafts: crafts
        )
    }

    private func stop(_ spot: LandSpot, trip: Int, key: String) -> LandStop {
        LandStop(spot: spot, bio: .forest, trip: trip, time: now, key: key, roll: 0)
    }

    func test沒成少一次記下那一對用完就不能湊() {
        let book = TripBook(folder: nil)
        let last = shot("r1")
        XCTAssertEqual(book.triesLeft(last), MixRule.tries)
        XCTAssertFalse(book.isTried(berry, hound))
        XCTAssertEqual(book.mix(berry, hound, shot: last, now: now), .missed(left: 1))
        XCTAssertTrue(book.isTried(hound, berry))
        XCTAssertEqual(book.mix(berry, guest, shot: last, now: now), .missed(left: 0))
        XCTAssertNil(book.mix(berry, .fire, shot: last, now: now))
        XCTAssertTrue(book.sheet.mixes.isEmpty)
        // 換一顆就回到兩次，湊過沒成的還記得
        let next = shot("r2")
        XCTAssertEqual(book.triesLeft(next), MixRule.tries)
        XCTAssertTrue(book.isTried(berry, hound))
        XCTAssertNotNil(book.mix(.fire, berry, shot: next, now: now))
    }

    func test湊成一樣就收工時刻取整毫秒() throws {
        let book = TripBook(folder: nil)
        let recipe = try XCTUnwrap(MixRule.recipe(berry, .fire))
        let result = book.mix(.fire, berry, shot: shot("r1"), now: now + 0.5)
        XCTAssertEqual(result, .made(recipe, useful: true))
        XCTAssertEqual(book.sheet.mixes, ["jam": now])
        XCTAssertEqual(book.triesLeft(shot("r1")), 0)
        XCTAssertNil(book.mix(guest, .fire, shot: shot("r1"), now: now))
        // 已經湊成過的不再湊，也不扣次數
        XCTAssertNil(book.mix(berry, .fire, shot: shot("r2", made: [.jam: now]), now: now))
        XCTAssertEqual(book.triesLeft(shot("r2")), MixRule.tries)
    }

    func test手上沒有的同一樣的都不能湊() {
        let book = TripBook(folder: nil)
        XCTAssertNil(book.mix(.keep(.blade), berry, shot: shot("r1"), now: now))
        XCTAssertNil(book.mix(berry, berry, shot: shot("r1"), now: now))
        XCTAssertEqual(book.triesLeft(shot("r1")), MixRule.tries)
    }

    func test手上只有營火就不給湊() {
        let book = TripBook(folder: nil)
        var camp = shot("r1", end: .camped(minutes: 8))
        camp.items = [.fire]
        XCTAssertEqual(book.triesLeft(camp), 0)
    }

    func test那種地形都找完了就說用不到() throws {
        let recipe = try XCTUnwrap(MixRule.recipe(guest, hound))
        let far = LandSpot(x: 0, y: -2)
        let all = [far: stop(far, trip: 1, key: "r1")]
        let cases: [(open: [LandSpot: LandStop], useful: Bool)] = [([:], true), (all, false)]
        for (open, useful) in cases {
            let book = TripBook(folder: nil)
            let result = book.mix(guest, hound, shot: shot("r1", open: open), now: now)
            XCTAssertEqual(result, .made(recipe, useful: useful))
        }
    }

    /// 最後那顆沒有出門：次數還是算在前一顆有走的頭上。
    func test沒出門的那顆不給次數() {
        let book = TripBook(folder: nil)
        XCTAssertEqual(book.triesLeft(shot("r9", end: nil)), 0)
        // r2 只去拿了東西，沒有走開新的格子：次數照樣算在它頭上
        let open = [north: stop(north, trip: 1, key: "r1")]
        XCTAssertEqual(book.mix(berry, hound, shot: shot("r2"), now: now), .missed(left: 1))
        XCTAssertEqual(book.triesLeft(shot("r9", end: nil, open: open, went: "r2")), 1)
    }

    func test鼓樓湊成一樣再給兩次只給一輪() {
        let book = TripBook(folder: nil)
        let drums: Set<CraftKind> = [.drums]
        let first = shot("r1", crafts: drums)
        XCTAssertEqual(book.mix(berry, hound, shot: first, now: now), .missed(left: 1))
        XCTAssertNotNil(book.mix(berry, .fire, shot: first, now: now))
        XCTAssertEqual(book.triesLeft(first), MixRule.tries)
        // 這時候拆掉鼓樓，多給的就沒了
        XCTAssertEqual(book.triesLeft(shot("r1")), 0)
        let second = shot("r1", made: [.jam: now], crafts: drums)
        XCTAssertEqual(book.mix(berry, hound, shot: second, now: now), .missed(left: 1))
        XCTAssertNotNil(book.mix(guest, .fire, shot: second, now: now))
        XCTAssertEqual(book.triesLeft(second), 0)
        XCTAssertEqual(book.triesLeft(shot("r2", crafts: drums)), MixRule.tries)
    }

    func test走完後每收一顆都有兩次() {
        let book = TripBook(folder: nil)
        let first = shot("r1", end: nil, isDone: true)
        XCTAssertEqual(book.triesLeft(first), MixRule.tries)
        XCTAssertEqual(book.mix(berry, hound, shot: first, now: now), .missed(left: 1))
        XCTAssertNotNil(book.mix(berry, .fire, shot: first, now: now))
        XCTAssertEqual(book.triesLeft(first), 0)
        XCTAssertEqual(book.triesLeft(shot("r2", end: nil, isDone: true)), MixRule.tries)
    }

    func test走完後部落關著開始的那顆不給次數() {
        let book = TripBook(folder: nil)
        book.stay(TripBookSample.run("r2"))
        let closed = shot("r2", end: nil, isDone: true)
        XCTAssertEqual(book.triesLeft(closed), 0)
        let first = shot("r1", end: nil, isDone: true)
        XCTAssertEqual(book.mix(berry, hound, shot: first, now: now), .missed(left: 1))
        // 前一顆剩的還能用，但不會變回兩次
        XCTAssertEqual(book.triesLeft(closed), 1)
        XCTAssertEqual(book.triesLeft(shot("r3", end: nil, isDone: true)), MixRule.tries)
    }

    func test次數與湊過沒成的重開還在不帶出門() {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("TripBookMixTests-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = TripBook(folder: folder)
        XCTAssertNotNil(first.mix(berry, hound, shot: shot("r1"), now: now))
        let again = TripBook(folder: folder)
        XCTAssertEqual(again.triesLeft(shot("r1")), 1)
        XCTAssertTrue(again.isTried(berry, hound))
        XCTAssertEqual(again.cloudSheet, TripSheet())
    }
}
