@testable import Douzhang
import XCTest

/// 出門探險的字：每一樣發現、紀念物的名字、句子、圖一一對上且不重複，十二題都有字，不出現催人的字。
final class TripWordsTests: XCTestCase {
    private let items = TripFind.all.map { TripItem.find($0) }
        + TripKeep.allCases.map { TripItem.keep($0) }

    /// 全部問得到的字，一次查完
    private var everything: [String] {
        let places = TripPlace.allCases
        var list = items.flatMap { [WordsTrip.name($0), WordsTrip.line($0)] }
        list += places.flatMap { place in
            (1 ... 4).map { WordsTrip.camp(place, times: $0) }
                + (1 ... 2).map { WordsTrip.familiar(place, times: $0) }
                + [WordsTrip.campTitle(place), WordsTrip.backTitle(place)]
        }
        list += TripAsk.all.flatMap { question in
            [WordsTrip.ask(question.id)] + question.options.indices.flatMap { pick in
                [
                    WordsTrip.option(question.id, pick: pick),
                    WordsTrip.gains(question.options[pick]),
                ]
            }
        }
        list += tales.map { WordsTrip.tale($0) }
        list += [WordsTrip.fresh, WordsTrip.known, WordsTrip.peopleShort(1)]
        list += [WordsTrip.keepsEmpty, WordsTrip.shelfFull, WordsTrip.askSpoken]
        return list
    }

    private var tales: [Int] {
        TripAsk.all.flatMap { $0.options.flatMap { $0 } }.compactMap { perk in
            guard case let .tale(ask) = perk else { return nil }
            return ask
        }
    }

    func test名字與句子齊全不重複() {
        XCTAssertEqual(TripFind.all.count, 24)
        XCTAssertEqual(items.count, 35)
        let names = items.map { WordsTrip.name($0) }
        let lines = items.map { WordsTrip.line($0) }
        XCTAssertFalse(names.contains(""))
        XCTAssertFalse(lines.contains(""))
        XCTAssertEqual(Set(names).count, items.count)
        XCTAssertEqual(Set(lines).count, items.count)
    }

    func test名字句子圖對得上() {
        let tree = TripFind(place: .forest, tool: .blade, depth: 1)
        XCTAssertEqual(WordsTrip.name(tree), "老果樹")
        XCTAssertEqual(WordsTrip.line(tree), "砍開藤蔓才看到它，還在結果子。")
        // 每一樣一張圖，沒有兩樣共用，也沒有退回紮營那張
        let sprites = items.map { PixelArt.item($0) }
        for (index, sprite) in sprites.enumerated() {
            XCTAssertNotEqual(sprite, PixelArt.camp(), WordsTrip.name(items[index]))
            for other in sprites.dropFirst(index + 1) {
                XCTAssertNotEqual(sprite, other, WordsTrip.name(items[index]))
            }
        }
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

    func test十二題兩個選項都有字() {
        XCTAssertEqual(TripAsk.all.count, 12)
        for question in TripAsk.all {
            XCTAssertFalse(WordsTrip.ask(question.id).isEmpty)
            XCTAssertEqual(question.options.count, 2)
            let first = WordsTrip.option(question.id, pick: 0)
            let second = WordsTrip.option(question.id, pick: 1)
            XCTAssertFalse(first.isEmpty)
            XCTAssertFalse(second.isEmpty)
            XCTAssertNotEqual(first, second)
            for perks in question.options {
                XCTAssertFalse(WordsTrip.gains(perks).isEmpty)
            }
        }
        XCTAssertEqual(WordsTrip.ask(0), "")
        XCTAssertEqual(WordsTrip.option(13, pick: 0), "")
        XCTAssertEqual(WordsTrip.option(1, pick: 2), "")
        XCTAssertEqual(tales.count, 3)
        for ask in tales {
            XCTAssertFalse(WordsTrip.tale(ask).isEmpty)
        }
    }

    func test剩下那樣工具寫出真的那一樣() {
        let blade = [1: TripAnswer(pick: 0, at: 1)]
        let jar = [1: TripAnswer(pick: 1, at: 1)]
        XCTAssertEqual(TripPerk.spareTool.settled(blade), .tool(.jar))
        XCTAssertEqual(TripPerk.spareTool.settled(jar), .tool(.blade))
        XCTAssertEqual(WordsTrip.gain(.tool(.jar)), "多了水罐")
        XCTAssertEqual(TripPerk.folk.settled(blade), .folk)
    }

    func test紮營四句走熟兩句輪流() {
        for place in TripPlace.allCases {
            let camps = (1 ... 4).map { WordsTrip.camp(place, times: $0) }
            XCTAssertEqual(Set(camps).count, 4)
            XCTAssertEqual(WordsTrip.camp(place, times: 5), camps[0])
            XCTAssertEqual(WordsTrip.camp(place, times: 0), camps[0])
            let known = (1 ... 2).map { WordsTrip.familiar(place, times: $0) }
            XCTAssertEqual(Set(known).count, 2)
            XCTAssertEqual(WordsTrip.familiar(place, times: 3), known[0])
        }
    }

    func test膠囊的字() {
        let near = TripFind(place: .mountain, tool: .jar, depth: 1)
        let deep = TripFind(place: .forest, tool: .torch, depth: 2)
        XCTAssertEqual(WordsTrip.capsule(near, left: 24.2), "去山上・帶水罐，還要走 25 分鐘")
        XCTAssertEqual(WordsTrip.capsule(deep, left: nil), "去森林深處・帶火把")
        // 作廢過頭的路剩 0 分：不寫 0
        XCTAssertEqual(WordsTrip.left(0), "還要走 1 分鐘")
    }

    func test不催人不出現禁字() {
        let banned = ["失敗", "錯過", "你還沒", "快回來", "全部看完", "解鎖", "旅程", "村子"]
        for text in everything {
            XCTAssertFalse(text.isEmpty)
            for word in banned {
                XCTAssertFalse(text.contains(word), text)
            }
        }
    }
}
