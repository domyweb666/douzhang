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

/// 部落第三批的名字（WordsTribe）：五個時代、每條線五棟，還有帶著新時代的那幾句。
final class TribeNameWordsTests: XCTestCase {
    func test每個時代都有名字而且互不相同() {
        let names = TribeEra.allCases.map { WordsTribe.eraName($0) }
        XCTAssertEqual(names.count, TribeRule.eraHours.count)
        XCTAssertFalse(names.contains(""))
        XCTAssertEqual(Set(names).count, names.count)
        XCTAssertEqual(WordsTribe.eraName(.iron), "鐵器時代")
        XCTAssertEqual(WordsTribe.eraName(.city), "城邦時代")
    }

    func test每條線的名字跟大房子一樣多而且全部互不相同() {
        var all: [String] = []
        for god in TribeGod.allCases {
            let names = WordsTribe.buildings(god)
            XCTAssertEqual(names.count, TribeRule.tiers, "\(god)")
            XCTAssertFalse(names.contains(""), "\(god)")
            XCTAssertEqual(Set(names).count, names.count, "\(god)")
            all += names
        }
        XCTAssertEqual(all.count, TribeGod.allCases.count * TribeRule.tiers)
        XCTAssertEqual(Set(all).count, all.count)
    }

    func test第幾棟叫什麼超出範圍是空字串() {
        XCTAssertEqual(WordsTribe.buildingName(.forge, tier: 4), "鐵匠鋪")
        XCTAssertEqual(WordsTribe.buildingName(.forge, tier: 5), "大熔爐")
        XCTAssertEqual(WordsTribe.buildingName(.wisdom, tier: 5), "圖書館")
        XCTAssertEqual(WordsTribe.thingName(.nameless, tier: 5), "塔樓")
        for god in TribeGod.allCases {
            XCTAssertEqual(WordsTribe.buildingName(god, tier: TribeRule.tiers + 1), "")
            XCTAssertEqual(WordsTribe.buildingName(god, tier: 0), "")
            XCTAssertEqual(WordsTribe.buildingName(god, tier: -1), "")
            // 小東西跟這條線的每一棟都不同名
            XCTAssertFalse(WordsTribe.buildings(god).contains(WordsTribe.smallName(god)))
        }
    }

    func test新時代的句子與第六排都講得通() {
        XCTAssertEqual(WordsTribeUI.eraOpened(.iron), "進了鐵器時代，多開了一排地")
        XCTAssertEqual(WordsTribeUI.eraOpened(.city), "進了城邦時代，多開了一排地")
        XCTAssertEqual(WordsTribeUI.eraChipSpoken(.city), "日記，城邦時代")
        XCTAssertEqual(WordsTribe.eraAhead(.iron, hours: 2), "離鐵器時代還有 2 小時")
        XCTAssertEqual(
            WordsTribeUI.rowLocked(.city, hours: 1.5),
            "城邦時代才會開墾到這裡，還差 1 小時 30 分"
        )
        let columns = TribeRule.gridColumns
        let last = TribeRule.plotCount - 1
        XCTAssertEqual(WordsTribeUI.plotSpoken(.empty, index: last), "空地，第 6 排第 6 塊")
        XCTAssertEqual(
            WordsTribeUI.plotSpoken(.locked(.iron), index: columns * 4),
            "第 5 排，鐵器時代才會開墾"
        )
        XCTAssertEqual(
            WordsTribeUI.plotSpoken(.locked(.city), index: columns * 5),
            "第 6 排，城邦時代才會開墾"
        )
    }
}
