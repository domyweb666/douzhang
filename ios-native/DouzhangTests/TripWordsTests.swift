@testable import Douzhang
import XCTest

/// 出門、地圖、湊東西的字：每一樣東西的名字與句子齊全不重複，沒湊成的句子填得滿，
/// 十二題都有字，不出現催人的字。
final class TripWordsTests: XCTestCase {
    private let spot = LandSpot(x: 2, y: -1)

    /// 四種都算：營火、發現、紀念物、湊出來的
    private var items: [TripItem] {
        var list: [TripItem] = [.fire]
        list += TripFind.all.map { .find($0) }
        list += TripKeep.allCases.map { .keep($0) }
        list += MixKind.allCases.map { .made($0) }
        return list
    }

    private func stop(
        find: TripFind? = nil,
        isBase: Bool = false,
        way: LandWay? = nil,
        roll: Int = 0
    ) -> LandStop {
        LandStop(
            spot: spot,
            bio: .forest,
            trip: 3,
            time: 0,
            key: "a1",
            find: find,
            isBase: isBase,
            way: way,
            roll: roll
        )
    }

    /// 全部問得到的字，一次查完
    private var everything: [String] {
        var list = items.flatMap { [WordsTrip.name($0), WordsTrip.line($0)] }
        list += MixKind.allCases.flatMap { [WordsMix.hint($0), WordsMix.made($0)] }
        list += MixRule.all.compactMap(\.effect).map { WordsMix.effect($0) }
        list += LandBio.allCases.flatMap { [WordsLand.bioName($0)] + (WordsLand.sights[$0] ?? []) }
        list += TripAsk.all.flatMap { question in
            [WordsTrip.ask(question.id)] + (0 ... 1).flatMap { pick in
                [
                    WordsTrip.option(question.id, pick: pick),
                    WordsTrip.gains(TripAsk.perks(question.id, pick: pick, [:])),
                ]
            }
        }
        list += tales.map { WordsTrip.tale($0) }
        list += [WordsMix.anyClue, WordsMix.again, WordsMix.enough, WordsMix.spent]
        list += [WordsLand.home, WordsLand.cloud, WordsTrip.camp(5), WordsTrip.backLine]
        list += [WordsTrip.someone, WordsTrip.someoneHint, WordsTrip.askSpoken]
        return list
    }

    private var tales: [Int] {
        TripAsk.all.flatMap { $0.options.flatMap { $0 } }.compactMap { perk in
            guard case let .tale(ask) = perk else { return nil }
            return ask
        }
    }

    // MARK: 東西

    func test四種東西的名字與句子齊全不重複() {
        XCTAssertEqual(items.count, 1 + 24 + 6 + 28)
        let names = items.map { WordsTrip.name($0) }
        let lines = items.map { WordsTrip.line($0) }
        XCTAssertFalse(names.contains(""))
        XCTAssertFalse(lines.contains(""))
        XCTAssertEqual(Set(names).count, items.count)
        XCTAssertEqual(Set(lines).count, items.count)
        let tree = TripFind(place: .forest, number: 3)
        XCTAssertEqual(WordsTrip.name(tree), "老果樹")
        XCTAssertEqual(WordsTrip.line(tree), "砍開藤蔓才看到它，還在結果子。")
    }

    func test不跟房子小東西精怪同名() {
        var taken = Set<String>()
        for god in TribeGod.allCases {
            taken.formUnion(WordsTribe.buildings(god))
            taken.insert(WordsTribe.smallName(god))
        }
        for kind in TribeSpiritKind.allCases {
            taken.insert(WordsTribe.spiritName(kind))
            taken.insert(WordsTribe.ritualName(kind))
        }
        for item in items {
            XCTAssertFalse(taken.contains(WordsTrip.name(item)), WordsTrip.name(item))
        }
    }

    // MARK: 湊東西

    func test二十八樣都有提示() {
        XCTAssertEqual(WordsMix.entries.count, MixKind.allCases.count)
        let hints = MixKind.allCases.map { WordsMix.hint($0) }
        XCTAssertFalse(hints.contains(""))
        XCTAssertEqual(Set(hints).count, hints.count)
        XCTAssertEqual(WordsMix.clue(nil), WordsMix.anyClue)
        XCTAssertEqual(WordsMix.clue(MixRule.all.first), "村民說：「\(hints[0])」")
    }

    func test沒湊成的句子填完沒有剩下的括號() {
        let all = items
        for (index, one) in all.enumerated() {
            for two in all.dropFirst(index + 1) where MixRule.recipe(one, two) == nil {
                let line = WordsMix.flop(one, two)
                XCTAssertFalse(line.isEmpty, "\(one.id) \(two.id)")
                XCTAssertFalse(line.contains("{") || line.contains("}"), line)
                // 先挑哪一樣都講同一句
                XCTAssertEqual(WordsMix.flop(two, one), line)
            }
        }
    }

    func test工具那幾句講的是另外那一樣() {
        let dog = TripItem.find(TripFind(place: .forest, number: 1))
        for tool in [TripItem.fire, .keep(.blade), .keep(.jar)] {
            XCTAssertTrue(WordsMix.flop(tool, dog).contains(WordsTrip.name(dog)))
        }
    }

    // MARK: 走到一格

    func test走到一格講什麼() {
        let honey = TripFind(place: .forest, number: 4)
        let way = LandWay(east: 1, south: -1, near: true)
        XCTAssertEqual(
            WordsLand.told(stop(find: honey)),
            "第 3 趟，蜂蜜。被叮了十一下，每個人都說值得。"
        )
        XCTAssertNil(WordsLand.extra(stop(way: way)))
        XCTAssertNotNil(WordsLand.extra(stop(find: honey, way: way)))
        XCTAssertNotNil(WordsLand.extra(stop(find: honey, isBase: true)))
        XCTAssertEqual(WordsLand.title(stop(isBase: true)), "帳篷")
        XCTAssertEqual(WordsLand.title(stop(way: way)), "一排腳印")
        XCTAssertEqual(WordsLand.line(stop(way: way)), "往東北邊去了，土還是濕的。")
        XCTAssertEqual(WordsLand.title(stop()), "森林")
        for roll in [0, 7, 999, -1] {
            XCTAssertFalse(WordsLand.line(stop(roll: roll)).isEmpty)
        }
    }

    func test收下後那句與紮營() {
        let berry = TripFind(place: .river, number: 1)
        let brought = TripEnd.walked([stop(), stop(find: berry)])
        XCTAssertEqual(WordsTrip.welcome(brought, era: nil), "他們回來了，帶了野莓")
        XCTAssertEqual(WordsTrip.welcome(.walked([stop()]), era: nil), "他們從森林回來了")
        XCTAssertEqual(WordsTrip.welcome(.walked([]), era: nil), "他們回來了")
        XCTAssertEqual(WordsTrip.welcome(.hauled, era: nil), "他們搬了一趟東西回來")
        // 不到一分鐘的不寫 0
        XCTAssertTrue(WordsTrip.camp(0.4).contains("這 1 分鐘"))
        XCTAssertEqual(WordsTrip.thingsTitle(made: 0), "他們的東西")
        XCTAssertEqual(WordsTrip.thingsTitle(made: 7), "湊出 7 樣")
    }

    // MARK: 提問

    func test十二題兩個選項都有字與得到什麼() {
        XCTAssertEqual(TripAsk.all.count, 12)
        for question in TripAsk.all {
            XCTAssertFalse(WordsTrip.ask(question.id).isEmpty)
            XCTAssertEqual(question.options.count, 2)
            let first = WordsTrip.option(question.id, pick: 0)
            let second = WordsTrip.option(question.id, pick: 1)
            XCTAssertFalse(first.isEmpty)
            XCTAssertFalse(second.isEmpty)
            XCTAssertNotEqual(first, second)
            for pick in 0 ... 1 {
                let perks = TripAsk.perks(question.id, pick: pick, [:])
                XCTAssertFalse(perks.isEmpty)
                XCTAssertFalse(perks.map { WordsTrip.gain($0) }.contains(""))
            }
        }
        XCTAssertEqual(WordsTrip.ask(0), "")
        XCTAssertEqual(WordsTrip.option(13, pick: 0), "")
        XCTAssertEqual(WordsTrip.option(1, pick: 2), "")
        XCTAssertEqual(tales, [2, 4, 5, 7, 8, 9, 11])
        for ask in tales {
            XCTAssertFalse(WordsTrip.tale(ask).isEmpty)
        }
    }

    func test不催人不出現禁字() {
        let banned = ["失敗", "錯過", "你還沒", "快回來", "全部看完", "解鎖", "旅程", "村子", "番茄"]
        for text in everything {
            XCTAssertFalse(text.isEmpty)
            for word in banned {
                XCTAssertFalse(text.contains(word), text)
            }
        }
    }
}
