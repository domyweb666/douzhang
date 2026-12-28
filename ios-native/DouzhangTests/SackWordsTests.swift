@testable import Douzhang
import XCTest

/// 開包的字：休息那一行、念的那一句、稀有的東西，還有不准出現的詞。
final class SackWordsTests: XCTestCase {
    func test休息那一行照等級寫() {
        let line = { WordsTribeUI.gain($0) }
        XCTAssertEqual(line(SackShowSample.gain(.c)), "C 級　石頭 +45")
        XCTAssertEqual(line(SackShowSample.gain(.c, bonus: 13)), "C 級　石頭 +58（技術給 13 份）")
        XCTAssertEqual(line(SackShowSample.gain(.a)), "A 級　石頭 +68（多帶 23 份）")
        XCTAssertEqual(
            line(SackShowSample.gain(.a, bonus: 13)),
            "A 級　石頭 +81（多帶 23 份、技術給 13 份）"
        )
        XCTAssertEqual(
            line(SackShowSample.gain(.s, rare: .berries)),
            "S 級　石頭 +90（多帶 45 份），還帶回野莓"
        )
        XCTAssertEqual(
            line(SackShowSample.gain(.b, isFirst: true)),
            "部落點起了營火。B 級　石頭 +54（多帶 9 份）"
        )
    }

    func test念的那一句() {
        XCTAssertEqual(WordsSack.spoken(SackShowSample.gain(.c)), "C 級，石頭 45 份。")
        XCTAssertEqual(
            WordsSack.spoken(SackShowSample.gain(.a, bonus: 13)),
            "A 級，石頭 45 份，技術給 13 份，多帶 23 份。"
        )
        XCTAssertEqual(
            WordsSack.spoken(SackShowSample.gain(.s, rare: .berries)),
            "S 級，石頭 45 份，多帶 45 份，還帶回野莓。"
        )
        let sack = SackOpen(grade: .a, extra: 23, rare: nil)
        XCTAssertEqual(
            WordsPixelRack.gotTail(goods: .stone, amount: 68, sack: sack),
            "，換到石頭 68 份，A 級，多帶 23 份"
        )
        XCTAssertEqual(WordsPixelRack.gotTail(goods: .stone, amount: 68), "，換到石頭 68 份")
    }

    func test二十四樣都有名字與那一句而且跟以前一字不差() {
        XCTAssertEqual(SackRare.allCases.count, 24)
        XCTAssertEqual(Set(SackRare.allCases.map(WordsSack.name)).count, 24)
        XCTAssertEqual(Set(SackRare.allCases.map(WordsSack.story)).count, 24)
        let finds = TripFind.all.map { WordsTrip.name($0) + WordsTrip.line($0) }
        let keeps = TripKeep.allCases.map { WordsTrip.name($0) + WordsTrip.line($0) }
        let old = Set(finds + keeps)
        for rare in SackRare.allCases {
            XCTAssertFalse(WordsSack.story(rare).isEmpty)
            XCTAssertTrue(old.contains(WordsSack.name(rare) + WordsSack.story(rare)), rare.rawValue)
        }
    }

    func test不催不安慰() {
        var all = SackRare.allCases.map(WordsSack.brought)
        for grade in SackGrade.allCases {
            let gain = SackShowSample.gain(grade, bonus: 13, rare: grade == .s ? .dog : nil)
            all += [WordsSack.line(gain), WordsSack.spoken(gain), WordsSack.note(grade)]
            all += [WordsSack.extra(grade), WordsSack.level(grade)]
        }
        all += [WordsSack.title(tag: "工作", minutes: 45), WordsSack.base(minutes: 45)]
        all += [WordsSack.rare, WordsSack.tech]
        for word in ["差一點", "可惜", "運氣", "手氣", "抽", "中", "再試一次"] {
            XCTAssertFalse(all.contains { $0.contains(word) }, word)
        }
    }
}
