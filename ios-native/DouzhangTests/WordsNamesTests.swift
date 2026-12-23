@testable import Douzhang
import XCTest

/// 部落接上地圖的字：全部的名字互不相同，九種建築與十四位客人都有字，不催人。
@MainActor
final class WordsNamesTests: XCTestCase {
    private var guests: [TripGuest] {
        (0 ..< GuestRule.count).flatMap { who in
            [
                TripGuest(number: who, who: who, isBack: false),
                TripGuest(number: who + GuestRule.count, who: who, isBack: true),
            ]
        }
    }

    /// 手上的東西
    private var items: [String] {
        var list: [TripItem] = [.fire]
        list += TripFind.all.map { .find($0) }
        list += TripKeep.allCases.map { .keep($0) }
        list += MixKind.allCases.map { .made($0) }
        return list.map { WordsTrip.name($0) }
    }

    /// 部落本來就有的：房子、小東西、精怪、儀式
    private var tribe: [String] {
        TribeGod.allCases.flatMap { WordsTribe.buildings($0) + [WordsTribe.smallName($0)] }
            + TribeSpiritKind.allCases.flatMap {
                [WordsTribe.spiritName($0), WordsTribe.ritualName($0)]
            }
    }

    private var crafts: [String] {
        CraftKind.allCases.map { WordsSpend.name($0) }
    }

    private var camps: [String] {
        (0 ... CampRule.levels.upperBound).map { WordsSpend.campName($0) }
    }

    /// 全部問得到的字，一次查完
    private var everything: [String] {
        var list = guests.flatMap { guest in
            [
                WordsGuest.host(guest), WordsGuest.says(guest), WordsGuest.line(guest),
                WordsGuest.hosted(guest, spot: LandSpot(x: 0, y: -2)),
                WordsGuest.arrived(guest), WordsGuest.lit(guest),
                WordsGuest.goal(guest, spot: LandSpot(x: 0, y: -2)),
                WordsGuest.history(guest), WordsGuest.hostedHistory(guest),
                WordsGuest.spoken(guest),
            ]
        }
        list += CraftKind.allCases.flatMap { kind in
            [WordsSpend.effect(kind), WordsSpend.idea(kind), WordsSpend.built(kind)]
        }
        list += CampRule.levels.flatMap { level in
            [
                WordsSpend.campEffect(level),
                WordsSpend.raised("東邊", to: level, folk: SpendSheet.folk(to: level)),
            ]
        }
        list += [WordsSpend.title, WordsSpend.total(0), WordsSpend.total(90)]
        list += [WordsSpend.campsDone, WordsSpend.plotHint, WordsSpend.ideas]
        list += [WordsSpend.foodBuy, WordsSpend.foodLine, WordsSpend.foodHeld]
        list += [WordsSpend.foodReady, WordsSpend.price(50, need: 12), WordsSpend.refunded(80)]
        list += [WordsGuest.calm, WordsGuest.atHome, WordsGuest.noRoom, WordsGuest.placed]
        list += [WordsGuest.litCells(1), WordsGuest.litCells(2), WordsGuest.shelf(guests)]
        list += [WordsTrip.hauledTitle, WordsTrip.hauledLine]
        return list
    }

    func test名字全部不重複() {
        let left = WordsGuest.entries.flatMap { [$0.name, $0.item] }
        let all = items + tribe + crafts + camps + left + [WordsSpend.food]
        XCTAssertFalse(all.contains(""))
        let twice = Dictionary(grouping: all) { $0 }.filter { $0.value.count > 1 }
        XCTAssertEqual(twice.keys.sorted(), [])
    }

    func test十四位客人都有字有圖() {
        XCTAssertEqual(WordsGuest.entries.count, GuestRule.count)
        for guest in guests {
            XCTAssertFalse(WordsGuest.name(guest.who).isEmpty)
            XCTAssertFalse(WordsGuest.item(guest.who).isEmpty)
            XCTAssertNotEqual(PixelArt.goody(guest.who), PixelArt.camp())
        }
        XCTAssertEqual(Set(guests.map { WordsGuest.says($0) }).count, guests.count)
        // 沒有這一位的不當掉
        XCTAssertEqual(WordsGuest.name(GuestRule.count), "")
        XCTAssertEqual(WordsGuest.item(-1), "")
    }

    func test九種建築都有字有圖() {
        XCTAssertEqual(CraftKind.allCases.count, 9)
        XCTAssertEqual(Set(CraftKind.allCases.map { WordsSpend.effect($0) }).count, 9)
        let pictures = CraftKind.allCases.map { PixelArt.craft($0) }
        for (index, one) in pictures.enumerated() {
            XCTAssertFalse(pictures.dropFirst(index + 1).contains(one), "\(index)")
        }
    }

    func test不催人不出現禁字() {
        let banned = [
            "失敗", "錯過", "你還沒", "快回來", "全部看完", "解鎖", "開啟", "旅程", "村子", "番茄",
            "趕快", "限時", " 0 份", "?",
        ]
        for text in everything {
            XCTAssertFalse(text.isEmpty)
            for word in banned {
                XCTAssertFalse(text.contains(word), text)
            }
        }
    }

    // MARK: 日記與卡片

    func test日記講得順() {
        let runner = TripGuest(number: 0, who: 4, isBack: false)
        let spot = LandSpot(x: 2, y: -2)
        let deeds: [TripDeed] = [
            .raised(spot, level: 1, time: 1),
            .hosted(runner, time: 2),
            .brought(runner, time: 3),
        ]
        XCTAssertEqual(deeds.map { WordsSpend.history($0) }, [
            "東北邊的帳篷改成草屋",
            "招待了怕高的信差",
            "怕高的信差留下綁在半山腰的布條",
        ])
        let entries = TribeHistory.entries([], found: [:], deeds: deeds)
        XCTAssertEqual(entries.map(\.time), [3, 2, 1])
        XCTAssertEqual(Set(entries.map(\.id)).count, 3)
    }

    func test蓋了新建築的日記用建築的名字() {
        let raise = TribeRaise(
            time: 1,
            typeId: CraftKind.cart.typeId,
            god: .nameless,
            tagName: "",
            tier: 1,
            plot: 3
        )
        XCTAssertEqual(WordsTribe.history(.built(raise)), "推車棚蓋好了")
    }

    func test拿到客人東西的那張卡() {
        let runner = TripGuest(number: 0, who: 4, isBack: false)
        var stop = LandStop(
            spot: LandSpot(x: 1, y: 0),
            bio: .mountain,
            trip: 3,
            time: 0,
            key: "a1",
            roll: 0
        )
        XCTAssertNil(WordsTrip.team(stop))
        stop.isTeam = true
        XCTAssertEqual(WordsTrip.team(stop), "第二隊自己走開的")
        stop.isThird = true
        XCTAssertEqual(WordsTrip.team(stop), "第三隊自己走開的")
        stop.guest = runner
        let face = TripFace(TripLast(key: "a1", time: 0, end: nil), stop: stop, gain: nil)
        XCTAssertEqual(face.title, "帶回來：綁在半山腰的布條")
        XCTAssertEqual(face.extra, WordsGuest.placed)
        XCTAssertEqual(face.sprite, PixelArt.goody(4))
        XCTAssertEqual(WordsTrip.welcome(.walked([stop]), era: nil), "他們回來了，帶了綁在半山腰的布條")
    }

    func test沒地方走的那趟有自己的卡() {
        let last = TripLast(key: "a1", time: 0, end: .hauled)
        let face = TripFace(last, stop: nil, gain: nil)
        XCTAssertEqual(face.title, WordsTrip.hauledTitle)
        XCTAssertEqual(face.line, WordsTrip.hauledLine)
    }
}
