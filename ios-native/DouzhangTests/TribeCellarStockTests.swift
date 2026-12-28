@testable import Douzhang
import XCTest

/// 倉庫每一種物資那一列（CellarStock，LL 規格 4.2、.analytics/05 的 M10、M11、M12）。
/// 一種物資一列，不寫標籤、不寫時間：一趟帶回哪種看下一樣缺什麼，跟標籤不是一對一。第 1 排每一樣都是自己那種 60、另一種 40。
final class TribeCellarStockTests: XCTestCase {
    /// t1 第 1 棟蓋好（100）、第 2 棟送了 120。
    private func site() -> [Int: TribePlot] {
        [0: TribeSample.plot("t1", tier: 1), 1: TribeSample.plot("t1", tier: 2, paid: 120)]
    }

    /// 每個標籤累計這麼多份、地上是這樣時，倉庫的每一列。
    private func rows(
        _ amounts: [String: Int],
        plots: [Int: TribePlot] = [:],
        gains: [TribeGoods: Int]? = [:],
        pin: String? = nil
    ) -> [CellarStock] {
        CellarStock.rows(
            shot(TribeSample.have(amounts), plots: plots, pin: pin),
            gains: gains
        )
    }

    private func shot(
        _ state: AppState,
        plots: [Int: TribePlot] = [:],
        pin: String? = nil
    ) -> TribeSnapshot {
        Tribe.snapshot(
            state,
            plots: plots,
            pin: pin.map { GrovePin(item: $0, time: TribeSample.now) },
            now: TribeSample.now
        )
    }

    func test每一列的欄位() throws {
        // 累計 300：第 1 棟 100、第 2 棟送了 120，倉庫剩 80；工地還要 180
        let shot = shot(TribeSample.have(["t1": 300]), plots: site(), pin: "earth:2")
        let list = CellarStock.rows(shot, gains: [.grain: 45])
        XCTAssertEqual(list.count, 1)
        let row = try XCTUnwrap(list.first)
        let stock = try XCTUnwrap(shot.stock("t1"))
        XCTAssertEqual(row.id, "grain")
        XCTAssertEqual(row.goods, .grain)
        XCTAssertEqual(row.balance, 80)
        XCTAssertEqual(row.balance, stock.balance)
        XCTAssertEqual(row.spent, 220)
        XCTAssertEqual(row.spent, stock.spent)
        XCTAssertEqual(row.gained, 45)
        XCTAssertEqual(row.goal?.tier, 2)
        XCTAssertEqual(row.goal?.isSite, true)
        XCTAssertEqual(row.goal?.want, 180)
        XCTAssertEqual(row.goal?.lack, 100)
        let share = try XCTUnwrap(row.share)
        XCTAssertEqual(share, 80.0 / 180.0, accuracy: 0.0001)
    }

    func test沒拿過的不列照物資的順序() {
        let amounts = ["t3": 40, "t1": 30]
        XCTAssertEqual(rows(amounts).map(\.id), ["grain", "pigment"])
        XCTAssertTrue(rows([:]).isEmpty)
        // 這週有進就列
        let gained = rows(amounts, gains: [.wood: 3, .stone: 1])
        XCTAssertEqual(gained.map(\.id), ["grain", "stone", "pigment", "wood"])
        XCTAssertEqual(gained.map(\.gained), [0, 1, 0, 3])
        // 字典裡是 0、負的：當沒有
        let none = rows(amounts, gains: [.stone: 0, .wood: -3])
        XCTAssertEqual(none.map(\.id), ["grain", "pigment"])
    }

    func test花光了還是列進度是零() throws {
        // 累計 100 都拿去蓋第 1 棟；下一樣是力量那條線的第 1 棟，要糧食 40
        let plots = [0: TribeSample.plot("t1", tier: 1)]
        let row = try XCTUnwrap(rows(["t1": 100], plots: plots, pin: "strength:1").first)
        XCTAssertEqual(row.balance, 0)
        XCTAssertEqual(row.spent, 100)
        XCTAssertEqual(row.goal?.want, 40)
        XCTAssertEqual(row.goal?.lack, 40)
        XCTAssertEqual(row.share, 0)
    }

    func test刪掉的標籤賺的照列自訂標籤是陶土() throws {
        var state = TreeSample.state(["t1": 30, TreeSample.custom: 40])
        let both = CellarStock.rows(shot(state), gains: [:])
        XCTAssertEqual(both.map(\.id), ["grain", "clay"])
        let own = try XCTUnwrap(both.last)
        XCTAssertEqual(own.goods, .clay)
        XCTAssertEqual(own.balance, 40)
        // 下一樣是農田：陶土 40 夠了
        XCTAssertEqual(own.goal?.lack, 0)
        TreeSample.remove("t1", from: &state)
        let left = CellarStock.rows(shot(state), gains: [:])
        XCTAssertEqual(left.map(\.id), ["grain", "clay"])
        XCTAssertEqual(left.first?.balance, 30)
    }

    func test進度最多滿格() {
        XCTAssertEqual(rows(["t1": 30]).first?.share, 0.5)
        XCTAssertEqual(rows(["t1": 60]).first?.share, 1)
        XCTAssertEqual(rows(["t1": 500]).first?.share, 1)
        XCTAssertEqual(rows(["t1": 500]).first?.goal?.lack, 0)
        XCTAssertEqual(rows(["t1": 500]).first?.balance, 500)
    }

    func test下一樣不用這一種就沒有進度() throws {
        var plots: [Int: TribePlot] = [:]
        for tier in 1 ... 5 {
            plots[tier - 1] = TribeSample.plot("t1", tier: tier)
        }
        // 五棟一共 3100，累計 3200：倉庫剩 100
        let row = try XCTUnwrap(rows(["t1": 3200], plots: plots, pin: "forge:1").first)
        XCTAssertEqual(row.balance, 100)
        XCTAssertEqual(row.spent, 3100)
        XCTAssertNil(row.goal)
        XCTAssertNil(row.share)
    }

    func test份數對不上帳整份是空的() throws {
        let found = rows(["t1": 300], plots: site(), gains: nil)
        XCTAssertEqual(found.map(\.id), ["grain"])
        XCTAssertEqual(found.map(\.gained), [nil])
        let row = try XCTUnwrap(found.first)
        XCTAssertEqual(WordsStore.flow(gained: row.gained, spent: row.spent), "一共花掉 220 份")
    }

    /// 文件第 7 節：還差幾份，倉庫跟首頁那一顆都從 TribeGoal 來。
    func test還差幾份跟下一樣是同一個數字() {
        // 農田（糧食 60、陶土 40）：糧食有 30、陶土夠；石頭用不到
        let shot = shot(TreeSample.state(["t1": 30, "t2": 10, TreeSample.custom: 40]))
        let list = CellarStock.rows(shot, gains: [:])
        XCTAssertEqual(list.map(\.id), ["grain", "stone", "clay"])
        for row in list {
            XCTAssertEqual(row.goal, TribeGoal.find(shot, goods: row.goods))
        }
        XCTAssertEqual(list.map { $0.goal?.lack }, [30, nil, 0])
        XCTAssertEqual(TribeGoal.find(shot)?.lack, 30)
    }
}

/// 倉庫那一列的字（WordsStore，.analytics/07 的 S-1、S-4 到 S-7）：0 的那一半不寫。
final class TribeCellarStockWordsTests: XCTestCase {
    func test標題() {
        XCTAssertEqual(WordsStore.title(.thisWeek), "這週進倉")
        XCTAssertEqual(WordsStore.title(.thisMonth), "這個月進倉")
        XCTAssertEqual(WordsStore.raresSpoken([.berries, .honey]), "村民帶回來的：野莓、蜂蜜")
        // 往前翻到以前的那一段，不能還寫「這週」
        XCTAssertEqual(WordsStore.title(.pastWeek), "那週進倉")
        XCTAssertEqual(WordsStore.title(.pastMonth), "那個月進倉")
        XCTAssertEqual(WordsStore.stockTitle, "每一種物資，離下一樣多遠")
        XCTAssertEqual(WordsStore.stockPlain, "每一種物資")
    }

    func test第一行現有是零寫用完了() {
        XCTAssertEqual(WordsStore.head(goods: .grain, balance: 145), "穀子　現有 145")
        XCTAssertEqual(WordsStore.head(goods: .stone, balance: 0), "石頭　用完了")
    }

    func test小字兩樣都有() {
        XCTAssertEqual(WordsStore.flow(gained: 45, spent: 60), "這週進 45 份。一共花掉 60 份")
        XCTAssertEqual(
            WordsStore.flow(gained: 45, spent: 60, span: .thisMonth),
            "這個月進 45 份。一共花掉 60 份"
        )
        XCTAssertEqual(WordsStore.flow(gained: 45, spent: 0, span: .pastWeek), "那週進 45 份")
    }

    func test小字缺一半的接法都沒有就不出現() {
        XCTAssertEqual(WordsStore.flow(gained: 0, spent: 60), "一共花掉 60 份")
        XCTAssertEqual(WordsStore.flow(gained: nil, spent: 60), "一共花掉 60 份")
        XCTAssertEqual(WordsStore.flow(gained: 45, spent: 0), "這週進 45 份")
        XCTAssertNil(WordsStore.flow(gained: 0, spent: 0))
        XCTAssertNil(WordsStore.flow(gained: nil, spent: 0))
    }

    func test每個標籤專注多久() {
        let work = TagType(id: "t2", name: "工作", len: 50, color: .pink)
        var tag = StatsTag(type: work, minutes: 90, beans: 2, share: 1)
        XCTAssertEqual(WordsStore.time(tag), "工作 1 小時 30 分")
        tag.removed = true
        XCTAssertEqual(WordsStore.time(tag), "\(Words.removedName("工作")) 1 小時 30 分")
    }

    func test下一樣三種句子() {
        XCTAssertEqual(
            WordsStore.next(name: "水井", lack: 200, isReady: false),
            "水井　還差 200 份"
        )
        // 自己這種夠了、另一種還差：不能說蓋得起，也不寫還差 0 份
        XCTAssertEqual(WordsStore.next(name: "水井", lack: 0, isReady: false), "水井　這種夠了")
        XCTAssertEqual(WordsStore.next(name: "水井", lack: 0, isReady: true), "蓋得起水井了")
        XCTAssertEqual(WordsStore.short(155), "還差 155 份")
    }
}
