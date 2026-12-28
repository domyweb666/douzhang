@testable import Douzhang
import XCTest

/// 倉庫每一種物資那一列（CellarStock，GG 規格 4.3、.analytics/05 的 M10、M11、M12）。
/// 一種物資一列，標籤只是這種物資的來源。第 1 排每一樣都是自己那種 60、另一種 40。
final class TribeCellarStockTests: XCTestCase {
    /// t1 第 1 棟蓋好（100）、第 2 棟送了 120。
    private func site() -> [Int: TribePlot] {
        [0: TribeSample.plot("t1", tier: 1), 1: TribeSample.plot("t1", tier: 2, paid: 120)]
    }

    /// 每個標籤累計這麼多份、地上是這樣時，倉庫的每一列。
    private func rows(
        _ amounts: [String: Int],
        plots: [Int: TribePlot] = [:],
        gains: [String: Int]? = [:],
        minutes: [String: Double] = [:],
        pin: String? = nil
    ) -> [CellarStock] {
        CellarStock.rows(
            shot(TribeSample.have(amounts), plots: plots, pin: pin),
            gains: gains,
            minutes: minutes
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
        let list = CellarStock.rows(shot, gains: ["grain": 45], minutes: ["t1": 89.6])
        XCTAssertEqual(list.count, 1)
        let row = try XCTUnwrap(list.first)
        let stock = try XCTUnwrap(shot.stock("t1"))
        XCTAssertEqual(row.id, "grain")
        XCTAssertEqual(row.god, .earth)
        XCTAssertEqual(row.goods, .grain)
        XCTAssertEqual(row.tagName, stock.tagName)
        XCTAssertEqual(row.color, stock.color)
        XCTAssertEqual(row.balance, 80)
        XCTAssertEqual(row.balance, stock.balance)
        XCTAssertEqual(row.spent, 220)
        XCTAssertEqual(row.spent, stock.spent)
        XCTAssertEqual(row.gained, 45)
        XCTAssertEqual(row.minutes, 90)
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
        // 這週有時間、這週有進：有一樣就列
        XCTAssertEqual(rows(amounts, minutes: ["t5": 25]).map(\.id), ["grain", "pigment", "hide"])
        let gained = rows(amounts, gains: ["wood": 3, "stone": 1])
        XCTAssertEqual(gained.map(\.id), ["grain", "stone", "pigment", "wood"])
        XCTAssertEqual(gained.map(\.gained), [0, 1, 0, 3])
        // 字典裡是 0、負的、不到半分鐘：當沒有
        let none = rows(amounts, gains: ["stone": 0, "wood": -3], minutes: ["t5": 0.4])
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
        let both = CellarStock.rows(shot(state), gains: [:], minutes: [:])
        XCTAssertEqual(both.map(\.id), ["grain", "clay"])
        let own = try XCTUnwrap(both.last)
        XCTAssertEqual(own.god, .nameless)
        XCTAssertEqual(own.goods, .clay)
        XCTAssertEqual(own.balance, 40)
        // 下一樣是農田：陶土 40 夠了
        XCTAssertEqual(own.goal?.lack, 0)
        TreeSample.remove("t1", from: &state)
        let left = CellarStock.rows(shot(state), gains: [:], minutes: ["t1": 30])
        XCTAssertEqual(left.map(\.id), ["grain", "clay"])
        XCTAssertEqual(left.first?.minutes, 30)
    }

    func test同一種物資的幾個標籤時間加起來() {
        let minutes = [TreeSample.custom: 25.0, TreeSample.other: 35.4]
        XCTAssertEqual(rows([:], minutes: minutes).map(\.id), ["clay"])
        XCTAssertEqual(rows([:], minutes: minutes).first?.minutes, 60)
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
        let found = rows(["t1": 300], plots: site(), gains: nil, minutes: ["t1": 90, "t2": 25])
        XCTAssertEqual(found.map(\.id), ["grain", "stone"])
        XCTAssertEqual(found.map(\.gained), [nil, nil])
        XCTAssertEqual(found.map(\.minutes), [90, 25])
        let row = try XCTUnwrap(found.first)
        XCTAssertEqual(
            WordsStore.flow(gained: row.gained, minutes: row.minutes, spent: row.spent),
            "這週 1 小時 30 分。一共花掉 220 份"
        )
    }

    /// 文件第 7 節：還差幾份，倉庫跟首頁那一顆都從 TribeGoal 來。
    func test還差幾份跟下一樣是同一個數字() {
        // 農田（糧食 60、陶土 40）：糧食有 30、陶土夠；石頭用不到
        let shot = shot(TreeSample.state(["t1": 30, "t2": 10, TreeSample.custom: 40]))
        let list = CellarStock.rows(shot, gains: [:], minutes: [:])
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
    }

    func test第一行現有是零寫用完了() {
        XCTAssertEqual(WordsStore.head(goods: .grain, tag: "一般", balance: 145), "穀子　一般　現有 145")
        XCTAssertEqual(WordsStore.head(goods: .stone, tag: "工作", balance: 0), "石頭　工作　用完了")
    }

    func test小字三樣都有() {
        XCTAssertEqual(
            WordsStore.flow(gained: 45, minutes: 90, spent: 60),
            "這週進 45 份，1 小時 30 分。一共花掉 60 份"
        )
        XCTAssertEqual(
            WordsStore.flow(gained: 300, minutes: 25, spent: 1200),
            "這週進 300 份，25 分。一共花掉 1200 份"
        )
    }

    func test小字切到月開頭跟著換() {
        XCTAssertEqual(
            WordsStore.flow(gained: 45, minutes: 90, spent: 60, span: .thisMonth),
            "這個月進 45 份，1 小時 30 分。一共花掉 60 份"
        )
        XCTAssertEqual(
            WordsStore.flow(gained: nil, minutes: 90, spent: 0, span: .pastWeek),
            "那週 1 小時 30 分"
        )
        XCTAssertEqual(
            WordsStore.flow(gained: 0, minutes: 0, spent: 60, span: .pastMonth),
            "一共花掉 60 份"
        )
    }

    func test小字缺一半的接法() {
        // 這週沒進：只寫一共花掉
        XCTAssertEqual(WordsStore.flow(gained: 0, minutes: 0, spent: 60), "一共花掉 60 份")
        XCTAssertEqual(WordsStore.flow(gained: nil, minutes: 0, spent: 60), "一共花掉 60 份")
        // 沒花過
        XCTAssertEqual(WordsStore.flow(gained: 45, minutes: 90, spent: 0), "這週進 45 份，1 小時 30 分")
        // 有時間、份數沒有（對不上帳，或今天的物資領完了）
        XCTAssertEqual(
            WordsStore.flow(gained: nil, minutes: 90, spent: 60),
            "這週 1 小時 30 分。一共花掉 60 份"
        )
        XCTAssertEqual(WordsStore.flow(gained: 0, minutes: 25, spent: 0), "這週 25 分")
        // 有份數、時間是 0
        XCTAssertEqual(WordsStore.flow(gained: 45, minutes: 0, spent: 60), "這週進 45 份。一共花掉 60 份")
        XCTAssertEqual(WordsStore.flow(gained: 45, minutes: 0, spent: 0), "這週進 45 份")
    }

    func test小字都沒有就不出現而且不寫零() {
        XCTAssertNil(WordsStore.flow(gained: 0, minutes: 0, spent: 0))
        XCTAssertNil(WordsStore.flow(gained: nil, minutes: 0, spent: 0))
        let gains: [Int?] = [nil, 0, 45]
        for gained in gains {
            for minutes in [0, 90] {
                let lines = [0, 60].compactMap {
                    WordsStore.flow(gained: gained, minutes: minutes, spent: $0)
                }
                for line in lines {
                    XCTAssertFalse(line.contains(" 0 "), line)
                    XCTAssertFalse(line.hasSuffix("。"), line)
                }
            }
        }
    }

    func test下一樣兩種句子() {
        XCTAssertEqual(WordsStore.next(name: "水井", lack: 200), "水井　還差 200 份")
        XCTAssertEqual(WordsStore.next(name: "水井", lack: 0), "蓋得起水井了")
        XCTAssertEqual(WordsStore.short(155), "還差 155 份")
    }
}
