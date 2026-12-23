@testable import Douzhang
import XCTest

/// 花掉物資的紀錄：寫出去讀回來、壞的逐筆跳過、幾台合起來、滿了先丟誰、備份來回。
@MainActor
final class TripBuyWireTests: XCTestCase {
    private let base = TribeSample.now
    private let spot = LandSpot(x: 3, y: -1)

    private func merged(_ one: TripSheet, _ two: TripSheet) -> TripSheet {
        TripJoin.merged(one, [two])
    }

    private func buy(
        _ parts: [String: Int],
        _ after: Millis = 0,
        at spot: LandSpot? = nil
    ) -> TripBuy {
        TripBuy(parts: parts, time: base + after, spot: spot)
    }

    private func sample() -> TripSheet {
        TripSheet(buys: [
            "camp:-4,0:1": buy(["t1": 40, "t2": 35]),
            "guest:0": buy(["t3": 80], 5, at: spot),
            "food:0": buy(["t1": 50], 6),
            "later:1": buy(["t1": 7], 7, at: spot),
        ])
    }

    // MARK: 讀寫

    func test鍵只收自己寫得出來的() {
        for text in ["camp:0,0:1", "camp:-4,12:2", "guest:0", "guest:31", "food:7"] {
            XCTAssertEqual(TripBuyKey(text)?.text, text)
        }
        let odd = [
            "", "camp", "camp:0,0", "camp:0,0:0", "camp:0,0:3", "camp:00,0:1",
            "camp:201,0:1", "camp:0,0:1:1", "guest:", "guest:-1", "guest:01", "guest:+1",
            "food:1.5", "Food:1", "hut:1",
        ]
        for text in odd {
            XCTAssertNil(TripBuyKey(text), text)
        }
    }

    func test寫出去讀回來一樣備份那一欄也是() throws {
        let sheet = sample()
        XCTAssertEqual(TripJoin.settled(sheet), sheet)
        let text = try XCTUnwrap(TripWire.text(sheet))
        XCTAssertEqual(TripWire.sheet(Data(text.utf8)), sheet)
        XCTAssertEqual(TripWire.text(sheet), text)
        let saved = try XCTUnwrap(TripSaved(sheet: sheet).text)
        XCTAssertEqual(TripSaved(Data(saved.utf8))?.sheet, sheet)
        // 不認得的留著，但不算花掉
        XCTAssertEqual(TripLedger(sheet.buys, seed: 7).spent, ["t1": 90, "t2": 35, "t3": 80])
    }

    func test壞的只跳過那一筆() {
        let long = String(repeating: "t", count: Params.cloudTribeIdChars + 1)
        let many = (0 ... Params.cloudPartsMost).map { #""x\#($0)":1"# }.joined(separator: ",")
        let buys = [
            #""guest:0":{"parts":{"t1":80},"at":1000.5,"spot":"3,-1"}"#,
            #""guest:1":{"parts":{"t1":80},"at":1000}"#,
            #""guest:2":{"parts":{"t1":80},"at":1000,"spot":"03,1"}"#,
            #""guest:3":{"parts":{"t1":80},"at":1000,"spot":"0,201"}"#,
            #""food:0":{"parts":{"t1":50},"at":1000}"#,
            #""food:1":{"parts":{"t1":-1},"at":1000}"#,
            #""food:2":{"parts":{"t1":100001},"at":1000}"#,
            #""food:3":{"parts":{"t1":1.5},"at":1000}"#,
            #""food:4":{"parts":{"":5},"at":1000}"#,
            #""food:5":{"parts":{"\#(long)":5},"at":1000}"#,
            #""food:6":{"parts":{\#(many)},"at":1000}"#,
            #""food:7":{"parts":{"t1":50},"at":5e12}"#,
            #""food:8":{"parts":{"t1":50}}"#,
            #""food:9":{"at":1000}"#,
            #""food:10":7"#,
        ]
        let text = #"{"v":1,"buys":{\#(buys.joined(separator: ","))}}"#
        let sheet = TripWire.sheet(Data(text.utf8))
        XCTAssertEqual(sheet?.buys, [
            "guest:0": TripBuy(parts: ["t1": 80], time: 1000, spot: spot),
            "food:0": TripBuy(parts: ["t1": 50], time: 1000, spot: nil),
        ])
        XCTAssertEqual(TripWire.sheet(Data(#"{"v":1,"buys":[]}"#.utf8)), TripSheet())
    }

    // MARK: 合

    func test兩台各買同一樣只算一次另一台的回來() {
        let mine = TripSheet(buys: ["camp:0,0:1": buy(["t1": 75], 1), "food:0": buy(["t2": 50])])
        let theirs = TripSheet(buys: ["camp:0,0:1": buy(["t2": 75]), "food:0": buy(["t1": 50])])
        let made = merged(mine, theirs)
        XCTAssertEqual(made, merged(theirs, mine))
        XCTAssertEqual(made.buys["camp:0,0:1"], buy(["t2": 75]))
        // 一樣早：字串小的贏
        XCTAssertEqual(made.buys["food:0"], buy(["t1": 50]))
        XCTAssertEqual(TripLedger(made.buys, seed: 7).spent, ["t1": 50, "t2": 75])
        XCTAssertEqual(TripLedger(made.buys, seed: 7).raises.count, 1)
    }

    /// 地圖收起來了（規格 4.2）：建築合起來一律拆掉、物資全退，那塊地的時刻留著讓別台跟著拿掉。
    func test兩台各蓋過地圖的建築合起來都拆掉物資全回來() {
        func sheet(_ index: Int, _ typeId: String) -> TribeSheet {
            let plot = TribePlot(
                typeId: CraftKind.coop.typeId,
                tier: TribeLand.craftTier,
                paid: CraftKind.coop.cost,
                startedAt: base,
                doneAt: base,
                parts: [typeId: CraftKind.coop.cost]
            )
            return TribeSheet(plots: [index: plot], marks: [index: base + Double(index)])
        }
        let made = TribeJoin.merged(sheet(2, "t1"), [sheet(9, "t2")])
        XCTAssertEqual(made, TribeJoin.merged(sheet(9, "t2"), [sheet(2, "t1")]))
        XCTAssertEqual(made.plots, [:])
        XCTAssertEqual(TribeLand.spent(made.plots), [:])
        XCTAssertEqual(made.marks, [2: base + 2, 9: base + 9])
        // 同一塊地同一刻：兩台算出同一份
        let same = [sheet(2, "t1"), sheet(2, "t2")]
        XCTAssertEqual(
            TribeJoin.merged(same[0], [same[1]]),
            TribeJoin.merged(same[1], [same[0]])
        )
    }

    private func sheet(_ dice: inout TripDice) -> TripSheet {
        var made = TripSheet()
        let keys = ["camp:0,0:1", "camp:0,0:2", "guest:0", "guest:1", "food:0", "later:1", ""]
        for key in keys where dice.pick([true, false]) {
            made.buys[key] = TripBuy(
                parts: [dice.pick(["t1", "t2"]): dice.pick([-1, 50, 80])],
                time: base + dice.pick([0, 0.5, 1, Double.nan]),
                spot: dice.pick([nil, spot, LandSpot(x: 999, y: 0)])
            )
        }
        return made
    }

    func test交換結合冪等() {
        var dice = TripDice(seed: 33)
        for round in 0 ..< 400 {
            let one = sheet(&dice)
            let two = sheet(&dice)
            let three = sheet(&dice)
            let pair = merged(one, two)
            XCTAssertEqual(pair, merged(two, one), "第 \(round) 輪")
            let left = merged(pair, three)
            XCTAssertEqual(left, merged(one, merged(two, three)), "第 \(round) 輪")
            XCTAssertEqual(left, TripJoin.merged(three, [two, one]), "第 \(round) 輪")
            XCTAssertEqual(merged(one, one), TripJoin.settled(one), "第 \(round) 輪")
            XCTAssertEqual(merged(pair, two), pair, "第 \(round) 輪")
        }
    }

    // MARK: 匯入

    func test舊備份沒有花費匯入時現有的留著() {
        let book = TripBook(folder: nil)
        book.take([sample()])
        let old = #"{"v":1,"orders":{"r1":"0,-1||||"}}"#
        book.hold(TripWire.sheet(Data(old.utf8)))
        book.adoptHeld(now: base)
        XCTAssertEqual(book.sheet.buys, sample().buys)
        XCTAssertEqual(Array(book.sheet.orders.keys), ["r1"])
    }

    /// 花費照帶；地圖的建築不進備份，舊備份裡的讀進來丟掉、別的地塊照收（規格 4.2）。
    func test備份檔來回花費還在地圖的建築不帶() throws {
        let plain = try StateEncoding.text(Store.blank())
        let coop = TribePlot(
            typeId: CraftKind.coop.typeId,
            tier: TribeLand.craftTier,
            paid: 80,
            startedAt: base,
            doneAt: base,
            parts: ["t1": 50, "t2": 30]
        )
        let half = BackupTrips.spliced(plain, sheet: sample())
        let small = TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: base, doneAt: base)
        XCTAssertEqual(BackupTribe.spliced(half, plots: [4: coop]), half)
        let text = BackupTribe.spliced(half, plots: [4: coop, 6: small])
        XCTAssertEqual(BackupTrips.sheet(in: text), sample())
        XCTAssertEqual(BackupTribe.plots(in: text), [6: small])
        let craft = #"{"typeId":"craft-coop","tier":1,"paid":80,"startedAt":1000,"doneAt":1000}"#
        let house = #"{"typeId":"t3","tier":0,"paid":50,"startedAt":1000,"doneAt":1000}"#
        let old = #"{"v":3,"tribe":{"v":2,"plots":{"4":\#(craft),"6":\#(house)}}}"#
        XCTAssertEqual(BackupTribe.plots(in: old)?.keys.sorted(), [6])
    }

    /// 第 2 版的檔裡地圖的建築（規格 4.2）：明細對不對都不收，只留那塊地的時刻，等於那一刻拆掉了。
    func test第二版的檔裡地圖的建築不收只留拆掉的時刻() {
        let head = #""typeId":"craft-coop","tier":1,"paid":80,"startedAt":1000,"doneAt":1000"#
        let odd = [#"{"t1":80}"#, #"{"t1":81}"#, #"{"t1":-1}"#, "7", #"{"t1":50,"t2":30}"#]
        for parts in odd {
            let text = #"{"v":2,"plots":{"3":{\#(head),"parts":\#(parts)}}}"#
            let sheet = TribeWire.sheet(Data(text.utf8))
            XCTAssertEqual(sheet?.plots, [:], parts)
            XCTAssertEqual(sheet?.marks, [3: 1000], parts)
        }
        // 沒付滿的、第幾棟不對的、比自己新的建築：不收
        for (from, into) in [(":80", ":79"), (":1,", ":2,"), ("coop", "moon")] {
            let changed = head.replacingOccurrences(of: from, with: into)
            let text = #"{"v":2,"plots":{"3":{\#(changed)}}}"#
            XCTAssertEqual(TribeWire.sheet(Data(text.utf8))?.plots, [:], into)
        }
    }
}

/// 筆數滿了先丟誰。
final class TripBuyFullTests: XCTestCase {
    private let base = TribeSample.now
    private let spot = LandSpot(x: 3, y: -1)

    private func merged(_ one: TripSheet, _ two: TripSheet) -> TripSheet {
        TripJoin.merged(one, [two])
    }

    func test出門紀錄滿了先丟只搬東西的() {
        let walk = TripOrder(legs: [[spot]])
        let idle = TripOrder(legs: [], haul: 5)
        var sheet = TripSheet()
        for index in 0 ..< TripRule.ordersMax {
            sheet.orders["r\(10000 + index)"] = walk
        }
        for index in 0 ..< 10 {
            sheet.orders["r\(90000 + index)"] = idle
        }
        let made = TripJoin.settled(sheet)
        XCTAssertEqual(made.orders.count, TripRule.ordersMax)
        XCTAssertTrue(made.orders.values.allSatisfy { $0 == walk })
        // 只丟得掉兩筆時，丟只搬東西的裡面最舊的
        for index in 0 ..< 8 {
            sheet.orders["r\(10000 + index)"] = nil
        }
        let less = TripJoin.settled(sheet)
        XCTAssertEqual(less.orders.values.filter { $0 == idle }.count, 8)
        XCTAssertNil(less.orders["r90001"])
        XCTAssertNotNil(less.orders["r90002"])
        XCTAssertNotNil(less.orders["r10008"])
    }

    func test花費滿了丟最新的怎麼合都一樣() {
        let sheets = [0, 2000, 3000].map { from -> TripSheet in
            var sheet = TripSheet()
            for number in from ..< from + 3000 {
                sheet.buys["guest:\(number)"] = TripBuy(
                    parts: ["t1": 1],
                    time: base + Double(number),
                    spot: spot
                )
            }
            return sheet
        }
        let left = merged(merged(sheets[0], sheets[1]), sheets[2])
        XCTAssertEqual(left.buys.count, TripRule.buysMax)
        XCTAssertNotNil(left.buys["guest:3999"])
        XCTAssertNil(left.buys["guest:4000"])
        XCTAssertEqual(left, merged(sheets[2], merged(sheets[1], sheets[0])))
    }
}
