@testable import Douzhang
import XCTest

/// 開包的字：休息那一行、念的那一句、稀有的東西，還有不准出現的詞。
final class SackWordsTests: XCTestCase {
    func test休息那一行照等級寫() {
        let line = { WordsTribeUI.gain($0) }
        XCTAssertEqual(line(SackShowSample.gain(.c)), "C 級　石頭 +45")
        XCTAssertEqual(line(SackShowSample.gain(.c, bonus: 13)), "C 級　石頭 +58（房子給 13 份）")
        XCTAssertEqual(line(SackShowSample.gain(.a)), "A 級　石頭 +68（多帶 23 份）")
        XCTAssertEqual(
            line(SackShowSample.gain(.a, bonus: 13)),
            "A 級　石頭 +81（多帶 23 份、房子給 13 份）"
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

    func test兩種物資各寫幾份念的加起來一樣() {
        var gain = SackShowSample.gain(.a, bonus: 13)
        gain.sure = [
            GroveShare(goods: .wood, amount: 43), GroveShare(goods: .stone, amount: 15),
        ]
        gain.more = [GroveShare(goods: .stone, amount: 23)]
        XCTAssertEqual(gain.shares.reduce(0) { $0 + $1.amount }, gain.amount)
        XCTAssertEqual(WordsTribeUI.gain(gain), "A 級　木頭 +43、石頭 +38")
        XCTAssertEqual(
            WordsSack.spoken(gain),
            "A 級，木頭 43 份、石頭 38 份，其中房子給 13 份，多帶 23 份。"
        )
        XCTAssertEqual(WordsSack.base(minutes: 45, given: 13), "這趟 45 分，房子給 13")
    }

    func test念的那一句() {
        XCTAssertEqual(WordsSack.spoken(SackShowSample.gain(.c)), "C 級，石頭 45 份。")
        XCTAssertEqual(
            WordsSack.spoken(SackShowSample.gain(.a, bonus: 13)),
            "A 級，石頭 45 份，房子給 13 份，多帶 23 份。"
        )
        XCTAssertEqual(
            WordsSack.spoken(SackShowSample.gain(.s, rare: .berries)),
            "S 級，石頭 45 份，多帶 45 份，還帶回野莓。"
        )
        let sack = SackOpen(grade: .a, extra: 23, rare: nil)
        let stone = [GroveShare(goods: .stone, amount: 68)]
        XCTAssertEqual(
            WordsPixelRack.gotSpoken(stone, sack: sack),
            "換到石頭 68 份，A 級，多帶 23 份"
        )
        XCTAssertEqual(WordsPixelRack.gotTail(stone), "，換到石頭 68 份")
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
        all += [WordsSack.rare, WordsSack.base(minutes: 45, given: 13)]
        for word in ["差一點", "可惜", "運氣", "手氣", "抽", "中", "再試一次"] {
            XCTAssertFalse(all.contains { $0.contains(word) }, word)
        }
    }
}
