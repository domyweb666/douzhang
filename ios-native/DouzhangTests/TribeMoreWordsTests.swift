@testable import Douzhang
import XCTest

/// 部落第二批的字（WordsTribeMore.swift）：半頁「這幾顆番茄蓋的」那一區、讀屏念精怪。
final class TribeMoreWordsTests: XCTestCase {
    private func source(doing: String, amount: Int = 25) -> TribeSource {
        TribeSource(
            key: "k1",
            time: Moment.local(2026, 12, 21, 9),
            doing: doing,
            minutes: 25,
            amount: amount
        )
    }

    func test這幾顆番茄蓋的那一區的字() {
        XCTAssertEqual(WordsTribeUI.sourcesTitle, "這幾顆番茄蓋的")
        XCTAssertEqual(WordsTribeUI.sourceAmount(25), "25 份")
        XCTAssertEqual(WordsTribeUI.sourcesMore(7), "還有 7 顆")
    }

    func test一列中間沒填在做什麼就是標籤名() {
        XCTAssertEqual(WordsTribeUI.sourceDoing(source(doing: "寫企劃"), tagName: "工作"), "寫企劃")
        XCTAssertEqual(WordsTribeUI.sourceDoing(source(doing: ""), tagName: "工作"), "工作")
    }

    func test讀屏念一列是日期在做什麼幾份() {
        let named = source(doing: "寫企劃")
        // 日期跟日記「發生過的事」同一個寫法
        let day = WordsTribeUI.historyDay(named.time)
        XCTAssertEqual(day, "12月21日")
        XCTAssertEqual(WordsTribeUI.sourceSpoken(named, tagName: "工作"), "\(day)，寫企劃，25 份")
        XCTAssertEqual(
            WordsTribeUI.sourceSpoken(source(doing: "", amount: 1), tagName: "工作"),
            "\(day)，工作，1 份"
        )
    }

    func test讀屏念精怪帶名字() {
        for kind in TribeSpiritKind.allCases {
            XCTAssertFalse(WordsTribe.spiritName(kind).isEmpty)
            XCTAssertEqual(
                WordsTribeUI.spiritSpoken(kind),
                "\(WordsTribe.spiritName(kind))，點兩下看說明"
            )
        }
        XCTAssertNotEqual(
            WordsTribeUI.spiritSpoken(.chatter),
            WordsTribeUI.spiritSpoken(.knocker)
        )
    }

    func test新字裡沒有村子也沒有不准用的詞() {
        let lines = [
            WordsTribeUI.sourcesTitle,
            WordsTribeUI.sourceAmount(25),
            WordsTribeUI.sourcesMore(7),
            WordsTribeUI.sourceSpoken(source(doing: ""), tagName: "工作"),
            WordsTribeUI.spiritSpoken(.chatter),
            WordsTribeUI.spiritSpoken(.knocker),
        ]
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            for banned in ["村子", "解鎖", "開啟", "旅程", " 0 份"] {
                XCTAssertFalse(line.contains(banned), "\(line) 裡有 \(banned)")
            }
        }
    }
}
