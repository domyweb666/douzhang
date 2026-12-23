@testable import Douzhang
import XCTest

/// 技術多給的物資：每趟多的、每天第一趟的。全部從紀錄與節點重新算（規格 1.6、7.1 第 6 條）。
final class TreeGainTests: XCTestCase {
    /// 11 月 3 日一開始：這一刻學會的，當天每一趟都算
    private let dawn = Moment.local(2026, 11, 3, 0)
    private let perTrip = TreeSample.key("t1", .tech, 3)
    private let daily = TreeSample.key("t1", .tech, 2)

    private func state(_ beans: [Bean], customs: [String] = []) -> AppState {
        var state = TribeSample.oneDay(beans)
        for typeId in customs {
            state.settings.types.append(TagType(id: typeId, name: typeId, len: 25, color: .red))
        }
        return state
    }

    private func bean(_ hour: Int, len: Double = 25, _ typeId: String = "t1") -> Bean {
        November.bean(3, hour, 0, len: len, typeId: typeId)
    }

    private func bonus(_ beans: [Bean], _ keys: [TreeKey], at time: Millis? = nil) -> TreeBonus {
        Tribe.bonus(state(beans), tree: TreeSample.log(keys, time: time ?? dawn))
    }

    func test沒點過會多給的節點就沒有加成() {
        let beans = [bean(9), bean(10)]
        XCTAssertEqual(bonus(beans, []), TreeBonus())
        // 便宜一成、祭典、不認得的鍵都不給物資
        var tree = TreeSample.log([TreeSample.key("t1", .tech, 1), TreeSample.key("t1", .rite, 3)])
        tree.nodes["spell:3:t1"] = TreeBuy(parts: [:], time: dawn)
        XCTAssertEqual(Tribe.bonus(state(beans), tree: tree), TreeBonus())
        XCTAssertEqual(Tribe.earned(state(beans), tree: tree), ["t1": 50])
    }

    func test學會之前的趟不補學會那一刻收下的算() {
        let early = bean(9)
        let later = bean(11)
        let learned = Moment.local(2026, 11, 3, 10)
        let found = bonus([early, later], [perTrip], at: learned)
        XCTAssertEqual(found.byType, ["t1": 3])
        XCTAssertEqual(found.byBean, [Tribe.key(of: later): 3])
        let tree = TreeSample.log([perTrip], time: learned)
        XCTAssertEqual(Tribe.earned(state([early, later]), tree: tree)["t1"], 53)
        // 剛好同一刻算；晚一毫秒才學會就沒有
        XCTAssertEqual(bonus([later], [perTrip], at: later.keptAt).byType, ["t1": 3])
        XCTAssertTrue(bonus([later], [perTrip], at: later.keptAt + 1).byType.isEmpty)
    }

    func test每趟多的只給用那個標籤專注的() {
        XCTAssertTrue(bonus([bean(9, "t2")], [perTrip]).byType.isEmpty)
        let both = [perTrip, TreeSample.key("t2", .tech, 3)]
        XCTAssertEqual(bonus([bean(9, "t2"), bean(10)], both).byType, ["t1": 3, "t2": 3])
    }

    func test不到十分鐘超過每日上限的沒有() {
        XCTAssertEqual(TreeRule.bonusMinutes, 10)
        XCTAssertTrue(bonus([bean(9, len: 9)], [perTrip, daily]).byType.isEmpty)
        XCTAssertEqual(bonus([bean(9, len: 10)], [perTrip, daily]).byType, ["t1": 13])
        // 延長的分鐘也算進長度
        let stretched = November.bean(3, 9, 0, len: 6, typeId: "t1", flow: 4)
        XCTAssertEqual(bonus([stretched], [perTrip]).byType, ["t1": 3])
        // 一天領完之後的那一趟換到 0 份，也就沒有加成
        let full = November.bean(3, 0, 0, len: 600)
        let over = bean(12)
        let found = bonus([full, over], [perTrip])
        XCTAssertEqual(found.byBean, [Tribe.key(of: full): 3])
    }

    func test一天只有第一趟有資格的拿每天那一份進那一趟的標籤() {
        // 第一趟太短沒資格；第二趟（工作）拿；第三趟沒有
        let beans = [bean(9, len: 5), bean(10, "t2"), bean(11)]
        let found = bonus(beans, [daily])
        XCTAssertEqual(found.byType, ["t2": 10])
        XCTAssertEqual(found.byBean, [Tribe.key(of: beans[1]): 10])
        // 隔天又有一份
        var next = state(beans)
        let tomorrow = November.bean(4, 9, 0, len: 25)
        next.days[Sample.key(4)] = November.day(tomorrow, November.bean(4, 10, 0, len: 25))
        let tree = TreeSample.log([daily], time: dawn)
        XCTAssertEqual(Tribe.bonus(next, tree: tree).byType, ["t1": 10, "t2": 10])
        XCTAssertEqual(Tribe.bonus(next, tree: tree).byBean[Tribe.key(of: tomorrow)], 10)
    }

    func test當天第一趟在學會之前那天就沒有() {
        let learned = Moment.local(2026, 11, 3, 9, 30)
        XCTAssertTrue(bonus([bean(9), bean(10)], [daily], at: learned).byType.isEmpty)
    }

    func test每天那一份最多五個來源同一位神同一排只算一次() {
        let customs = [TreeSample.custom, TreeSample.other]
        var keys = [
            daily, TreeSample.key("t3", .tech, 2), TreeSample.key("t4", .tech, 2),
            TreeSample.key(TreeSample.custom, .tech, 2), TreeKey.join(.almanac),
        ]
        let record = state([bean(9, "t5")], customs: customs)
        let five = Tribe.bonus(record, tree: TreeSample.log(keys, time: dawn))
        XCTAssertEqual(five.byType, ["t5": 50])
        // 第二個自訂標籤也學「炊煙」：還是只多 10 份
        keys.append(TreeSample.key(TreeSample.other, .tech, 2))
        let six = Tribe.bonus(record, tree: TreeSample.log(keys, time: dawn))
        XCTAssertEqual(six.byType, ["t5": 50])
    }

    func test兩個自訂標籤都學炊煙只算一次從早學的那一刻起() {
        let customs = [TreeSample.custom, TreeSample.other]
        var tree = TreeSample.log(
            [TreeSample.key(TreeSample.custom, .tech, 2)],
            time: Moment.local(2026, 11, 3, 12)
        )
        tree.nodes[TreeSample.key(TreeSample.other, .tech, 2).text] = TreeBuy(
            parts: [:],
            time: Moment.local(2026, 11, 3, 8)
        )
        let found = Tribe.bonus(state([bean(9), bean(13)], customs: customs), tree: tree)
        XCTAssertEqual(found.byType, ["t1": 10])
        XCTAssertEqual(found.byBean, [Tribe.key(of: bean(9)): 10])
    }

    func test刪掉第一趟第二趟接手() {
        let first = bean(9)
        let second = bean(10)
        XCTAssertEqual(bonus([first, second], [daily]).byBean, [Tribe.key(of: first): 10])
        XCTAssertEqual(bonus([second], [daily]).byBean, [Tribe.key(of: second): 10])
        // 算的時候照收下時刻排，不照存的先後
        XCTAssertEqual(bonus([second, first], [daily]).byBean, [Tribe.key(of: first): 10])
    }

    func test最後那趟換到的含加成另外寫是技術給的幾份() throws {
        let keys = [TreeSample.key("t2", .tech, 3), daily]
        let record = state([bean(9, "t2")])
        let tree = TreeSample.log(keys, time: dawn)
        let gain = try XCTUnwrap(Tribe.lastGain(record, tree: tree))
        XCTAssertEqual(gain.amount, 38)
        XCTAssertEqual(gain.bonus, 13)
        XCTAssertEqual(Tribe.lastGain(record)?.amount, 25)
        XCTAssertEqual(Tribe.lastGain(record)?.bonus, 0)
        XCTAssertEqual(Tribe.earned(record, tree: tree)["t2"], 38)
        let shot = Tribe.snapshot(record, plots: [:], tree: tree, now: TribeSample.now)
        XCTAssertEqual(shot.lastGain, gain)
        // 倉庫的進來那一欄含加成；點那顆付的 320 份算在出去
        let stock = try XCTUnwrap(shot.stocks.first { $0.id == "t2" })
        XCTAssertEqual(stock.earned, 38)
        XCTAssertEqual(stock.spent, 320)
        XCTAssertEqual(stock.balance, 0)
    }
}
