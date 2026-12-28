@testable import Douzhang
import XCTest

/// 科技樹的字（WordsTree、WordsTreeNodes）：93 顆的名字、每種效果與畫面的那一句、
/// 入口的膠囊、說明卡的鈕、讀屏。份數從外面帶進來，這裡只查句子怎麼組。
final class TreeWordsTests: XCTestCase {
    private let banned = ["番茄", "村子", "解鎖", "開啟", "旅程", "擁抱", "踏上", "賦能", "釋放", " 0 份"]

    private var houses: [String] {
        TribeGod.allCases.flatMap { WordsTribe.buildings($0) }
    }

    private var sides: [String] {
        TribeGod.allCases.flatMap { WordsTreeNodes.techs($0) + WordsTreeNodes.rites($0) }
    }

    private var joins: [String] {
        TreeJoinKind.allCases.map { WordsTreeNodes.joinName($0) }
    }

    private var perks: [TreePerk] {
        [
            .small(30), .allSmall(30), .cut(10), .allCut(5), .learnHalf, .allLearnHalf,
            .perTrip(3), .daily(10), .swap(2), .folk(1), .folk(2),
        ]
    }

    func test九十三顆都有名字而且不重複() {
        let names = houses + sides + joins
        XCTAssertEqual(houses.count, 30)
        XCTAssertEqual(sides.count, 60)
        XCTAssertEqual(joins.count, 3)
        XCTAssertFalse(names.contains { $0.isEmpty })
        XCTAssertEqual(Set(names).count, 93)
    }

    func test名字不跟小東西撞() {
        let smalls = Set(TribeGod.allCases.map { WordsTribe.smallName($0) })
        XCTAssertTrue(smalls.isDisjoint(with: sides + joins))
    }

    func test每條線每一欄都是五顆而且照排拿得到() {
        for god in TribeGod.allCases {
            XCTAssertEqual(WordsTreeNodes.techs(god).count, Tokens.TreePage.rows)
            XCTAssertEqual(WordsTreeNodes.rites(god).count, Tokens.TreePage.rows)
        }
        XCTAssertEqual(WordsTreeNodes.name(.tech, god: .earth, row: 1), "引水")
        XCTAssertEqual(WordsTreeNodes.name(.rite, god: .earth, row: 1), "祈雨")
        XCTAssertEqual(WordsTreeNodes.name(.learn, god: .earth, row: 1), "水井")
        XCTAssertEqual(WordsTreeNodes.name(.tech, god: .earth, row: 9), "")
        // 自訂標籤是無名之神那一條線
        let custom = TreeNode(typeId: "t1797000000000", branch: .learn, row: 1)
        XCTAssertEqual(WordsTreeNodes.name(custom), "長屋")
    }

    func test房子開出什麼() {
        XCTAssertEqual(WordsTreeNodes.opened(.earth, row: 1), ["引水", "祈雨", "倉庫的蓋法"])
        // 最後一棟後面沒有下一棟
        XCTAssertEqual(WordsTreeNodes.opened(.earth, row: 4), ["以物易物", "趕集"])
    }

    func test技術的那一句() {
        let god = WordsTribe.godName(.forge)
        func line(_ perk: TreePerk) -> String {
            WordsTreeNodes.perk(perk, god: .forge, tagName: "工作")
        }
        XCTAssertEqual(line(.small(30)), "石堆只要 30 份")
        XCTAssertEqual(line(.cut(10)), "\(god)的房子便宜一成")
        XCTAssertEqual(line(.learnHalf), "\(god)這條線學蓋法半價")
        XCTAssertEqual(line(.perTrip(3)), "用「工作」專注，每趟多 3 份")
        XCTAssertEqual(line(.allCut(5)), "所有線的房子再便宜半成")
        XCTAssertEqual(line(.daily(10)), "每天第一趟多 10 份")
        XCTAssertEqual(line(.swap(2)), "物資 2 份可以換別種 1 份")
        XCTAssertEqual(line(.folk(2)), "多兩個村民")
        XCTAssertEqual(WordsTreeNodes.share(20), "兩成")
        XCTAssertEqual(WordsTreeNodes.share(7), "7%")
    }

    func test每種效果每種畫面每顆合都有一句而且沒有不准用的詞() {
        var lines = perks.map { WordsTreeNodes.perk($0, god: .earth, tagName: "一般") }
        lines += TreeShow.allCases.map { WordsTreeNodes.show($0, god: .stars) }
        lines += TreeJoinKind.allCases.map { WordsTreeNodes.joinLine($0) }
        lines += houses + sides + joins
        lines += [
            WordsTree.emptyTitle, WordsTree.emptyBody, WordsTree.joinNote, WordsTree.joinPurse,
            WordsTree.pillSpoken(ready: 2), WordsTree.learnedHouse("水井"),
            WordsTree.plantLine("水井"), WordsTree.moveLine("水井"),
            WordsTree.swapNote(rate: 2, lot: 10), WordsTree.swapFull(2000),
            WordsTree.houseAhead(["引水"], cost: 300, goods: .grain),
        ]
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            for word in banned {
                XCTAssertFalse(line.contains(word), "\(line) 裡有 \(word)")
            }
        }
    }

    func test首頁膠囊有點得起的才帶顆數() {
        XCTAssertEqual(WordsTree.pill(ready: 0), "科技樹")
        XCTAssertEqual(WordsTree.pill(ready: 2), "科技樹 2")
        XCTAssertEqual(WordsTree.pillSpoken(ready: 0), "科技樹")
    }

    func test說明卡那顆鈕的字() {
        let well = TreeNode(typeId: "t1", branch: .learn, row: 1)
        XCTAssertEqual(WordsTree.ask(.learn(50)), "學會蓋法（50 份）")
        XCTAssertEqual(WordsTree.ask(.light(120)), "學會（120 份）")
        XCTAssertEqual(WordsTree.ask(.plant), "去部落選一塊地蓋")
        XCTAssertEqual(WordsTree.ask(.send), "回部落送物資")
        XCTAssertEqual(WordsTree.ask(.short(30)), "還差 30 份")
        XCTAssertEqual(WordsTree.ask(.wait([well])), "要先蓋好 水井")
        XCTAssertEqual(WordsTree.ask(.busy), "先把這條線的工地蓋完")
        XCTAssertEqual(WordsTree.ask(.built), "蓋好了")
        XCTAssertEqual(WordsTree.ask(.learned), "學會了")
    }

    func test說明卡與點亮之後的句子() {
        XCTAssertEqual(
            WordsTree.houseAhead(["引水", "祈雨", "倉庫的蓋法"], cost: 300, goods: .grain),
            "蓋好之後開出：引水、祈雨、倉庫的蓋法。蓋要 300 份穀子。"
        )
        XCTAssertEqual(WordsTree.houseOpened(["引水", "祈雨"]), "它開出了：引水、祈雨。")
        XCTAssertEqual(WordsTree.have(.grain, balance: 120, cost: 50), "穀子 120／50")
        XCTAssertEqual(WordsTree.learnedHouse("水井"), "學會蓋水井了，回部落選地")
        XCTAssertEqual(WordsTree.lit("引水", effect: "便宜一成"), "學會引水：便宜一成")
        XCTAssertEqual(WordsTree.lit("引水", effect: ""), "學會引水了")
        XCTAssertEqual(WordsTree.rising(0.4), "蓋到 40%")
        XCTAssertEqual(
            WordsTree.joinCost([(goods: .grain, amount: 100), (goods: .stone, amount: 100)]),
            "穀子 100＋石頭 100"
        )
    }

    func test分頁與節點念什麼() {
        XCTAssertEqual(WordsTree.count(lit: 3, of: 15), "3/15")
        XCTAssertEqual(
            WordsTree.tabSpoken("工作", lit: 3, of: 15, isHot: true),
            "工作，點亮 3 個，共 15 個，有可以點的"
        )
        XCTAssertEqual(
            WordsTree.tabSpoken("工作", lit: 0, of: 15, isHot: false),
            "工作，點亮 0 個，共 15 個"
        )
        XCTAssertEqual(
            WordsTree.nodeSpoken("水井", column: "房子", state: .open, under: "50 份", have: "穀子有 120"),
            "水井，房子，可以學，50 份，穀子有 120"
        )
        XCTAssertEqual(
            WordsTree.nodeSpoken("水井", column: "房子", state: .built, under: "蓋好了"),
            "水井，房子，蓋好了"
        )
    }

    func test換物資的字() {
        XCTAssertEqual(WordsTree.swapNote(rate: 2, lot: 10), "2 份換 1 份，最少換 10 份。先選要給的，再選要拿的。")
        XCTAssertEqual(WordsTree.swapGiveNote("一般", amount: 20), "一般，滿 20 份可以換")
        XCTAssertEqual(WordsTree.swapCount(gave: 100, got: 50), "給 100 份，拿到 50 份")
        XCTAssertEqual(WordsTree.swapGive(.grain), "給穀子")
        XCTAssertEqual(WordsTree.swapTake(.stone), "拿石頭")
        XCTAssertEqual(
            WordsTree.swapped(gave: 20, from: .grain, got: 10, into: .stone),
            "20 份穀子換成 10 份石頭"
        )
    }
}
