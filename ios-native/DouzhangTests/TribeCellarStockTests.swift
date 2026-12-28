@testable import Douzhang
import XCTest

/// 倉庫每一種物資那一列（CellarStock，GG 規格 4.3、.analytics/05 的 M10、M11、M12）。
/// 價錢表：房子 100、300、600、900、1200；學蓋法 0、50、80、120、150。測試的紀錄一分鐘換一份。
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
        minutes: [String: Double] = [:]
    ) -> [CellarStock] {
        let shot = TribeSample.shot(TribeSample.have(amounts), plots: plots)
        return CellarStock.rows(shot, gains: gains, minutes: minutes)
    }

    func test每一列的欄位() throws {
        // 累計 300：第 1 棟 100、第 2 棟送了 120，倉庫剩 80；工地還要 180
        let shot = TribeSample.shot(TribeSample.have(["t1": 300]), plots: site())
        let list = CellarStock.rows(shot, gains: ["t1": 45], minutes: ["t1": 89.6])
        XCTAssertEqual(list.count, 1)
        let row = try XCTUnwrap(list.first)
        let stock = try XCTUnwrap(shot.stocks.first { $0.id == "t1" })
        XCTAssertEqual(row.id, "t1")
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

    func test沒拿過的不列照設定裡的順序() {
        let amounts = ["t3": 40, "t1": 30]
        XCTAssertEqual(rows(amounts).map(\.id), ["t1", "t3"])
        XCTAssertTrue(rows([:]).isEmpty)
        // 這週有時間、這週有進：有一樣就列
        XCTAssertEqual(rows(amounts, minutes: ["t5": 25]).map(\.id), ["t1", "t3", "t5"])
        let gained = rows(amounts, gains: ["t4": 3, "t2": 1])
        XCTAssertEqual(gained.map(\.id), ["t1", "t2", "t3", "t4"])
        XCTAssertEqual(gained.map(\.gained), [0, 1, 0, 3])
        // 字典裡是 0、負的、不到半分鐘：當沒有
        let none = rows(amounts, gains: ["t2": 0, "t4": -3], minutes: ["t5": 0.4])
        XCTAssertEqual(none.map(\.id), ["t1", "t3"])
    }

    func test花光了還是列進度是零() throws {
        // 累計 100 都拿去蓋第 1 棟；第 2 棟還沒學：要 50 + 300
        let plots = [0: TribeSample.plot("t1", tier: 1)]
        let row = try XCTUnwrap(rows(["t1": 100], plots: plots).first)
        XCTAssertEqual(row.balance, 0)
        XCTAssertEqual(row.spent, 100)
        XCTAssertEqual(row.goal?.want, 350)
        XCTAssertEqual(row.goal?.lack, 350)
        XCTAssertEqual(row.share, 0)
    }

    func test刪掉的標籤不列自訂標籤照列() throws {
        var state = TreeSample.state(["t1": 30, TreeSample.custom: 40])
        let both = CellarStock.rows(TribeSample.shot(state), gains: [:], minutes: [:])
        XCTAssertEqual(both.map(\.id), ["t1", TreeSample.custom])
        let own = try XCTUnwrap(both.last)
        XCTAssertEqual(own.god, .nameless)
        XCTAssertEqual(own.goods, .clay)
        XCTAssertEqual(own.balance, 40)
        XCTAssertEqual(own.goal?.lack, 60)
        TreeSample.remove("t1", from: &state)
        // 刪掉的標籤這週有時間也不列
        let left = CellarStock.rows(TribeSample.shot(state), gains: [:], minutes: ["t1": 30])
        XCTAssertEqual(left.map(\.id), [TreeSample.custom])
    }

    func test進度最多滿格() {
        XCTAssertEqual(rows(["t1": 50]).first?.share, 0.5)
        XCTAssertEqual(rows(["t1": 100]).first?.share, 1)
        XCTAssertEqual(rows(["t1": 500]).first?.share, 1)
        XCTAssertEqual(rows(["t1": 500]).first?.goal?.lack, 0)
        XCTAssertEqual(rows(["t1": 500]).first?.balance, 500)
    }

    func test五棟都蓋好沒有下一樣也沒有進度() throws {
        var plots: [Int: TribePlot] = [:]
        for tier in 1 ... 5 {
            plots[tier - 1] = TribeSample.plot("t1", tier: tier)
        }
        // 五棟一共 3100，累計 3200：倉庫剩 100
        let row = try XCTUnwrap(rows(["t1": 3200], plots: plots).first)
        XCTAssertEqual(row.balance, 100)
        XCTAssertEqual(row.spent, 3100)
        XCTAssertNil(row.goal)
        XCTAssertNil(row.share)
    }

    func test份數對不上帳整份是空的() throws {
        let found = rows(["t1": 300], plots: site(), gains: nil, minutes: ["t1": 90, "t2": 25])
        XCTAssertEqual(found.map(\.id), ["t1", "t2"])
        XCTAssertEqual(found.map(\.gained), [nil, nil])
        XCTAssertEqual(found.map(\.minutes), [90, 25])
        let row = try XCTUnwrap(found.first)
        XCTAssertEqual(
            WordsStore.flow(gained: row.gained, minutes: row.minutes, spent: row.spent),
            "這週 1 小時 30 分。一共花掉 220 份"
        )
    }

    /// 文件第 7 節：還差幾份，倉庫跟首頁那一顆、這趟為誰專注都從 TribeGoal 來。
    func test還差幾份跟下一樣是同一個數字() {
        // t1 有工地、t2 會蓋第 2 棟了、t3 第 1 棟還不夠、t4 蓋得起、自訂標籤照算、t5 沒拿過
        let amounts = ["t1": 300, "t2": 250, "t3": 30, "t4": 500, TreeSample.custom: 40]
        var plots = site()
        plots[2] = TribeSample.plot("t2", tier: 1)
        let tree = TreeSample.log([TreeSample.key("t2", .learn, 1)])
        let shot = TribeSample.shot(TreeSample.state(amounts), plots: plots, tree: tree)
        let list = CellarStock.rows(shot, gains: [:], minutes: [:])
        XCTAssertEqual(list.map(\.id), ["t1", "t2", "t3", "t4", TreeSample.custom])
        for row in list {
            let found = TribeGoal.find(shot, typeId: row.id)
            let stock = shot.stocks.first { $0.id == row.id }
            XCTAssertNotNil(found)
            XCTAssertEqual(row.goal, found)
            XCTAssertEqual(row.balance, stock?.balance)
        }
        XCTAssertEqual(list.compactMap(\.goal).map(\.lack), [100, 200, 70, 0, 60])
        let lines = list.compactMap(\.goal).map { WordsStore.next($0) }
        let wanted = [
            "水井　還差 100 份",
            "窯　還差 200 份",
            "壁畫　還差 70 份",
            "蓋得起曆法石了",
            "小屋　還差 60 份",
        ]
        XCTAssertEqual(lines, wanted)
        // 這趟為誰專注那一行寫的是同一個數字
        let lack = list.first { $0.id == "t2" }?.goal?.lack ?? 0
        XCTAssertEqual(WordsPixelSheet.godsNext(name: "窯", lack: lack), "下一樣：窯，還差 200 份")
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
