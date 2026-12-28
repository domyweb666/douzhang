@testable import Douzhang
import XCTest

/// 第 4 版存檔的測試共用的假資料。
enum GroveSample {
    static let now = TribeSample.now

    /// 一棵樹蓋的一塊，照原價付清。
    static func plot(_ text: String, tag: String = "t2", at time: Millis = now) -> TribePlot {
        let item = GroveItem(text)
        let base = item?.base ?? [:]
        var parts: [String: Int] = [:]
        for (goods, amount) in base {
            parts[goods.rawValue] = amount
        }
        return TribePlot(
            typeId: tag,
            tier: item?.tier ?? 0,
            paid: base.values.reduce(0, +),
            startedAt: time,
            doneAt: time,
            parts: parts,
            item: text
        )
    }

    /// 新舊地塊、樹、carry、pin 都有的一份。
    static func sheet() -> TribeSheet {
        TribeSheet(
            plots: [
                0: TribeSample.plot("t1", tier: 1),
                3: plot("earth:2"),
                4: plot("earth:0", tag: "c1"),
            ],
            marks: [0: now, 3: now + 1, 4: now + 2, 9: now + 3],
            tree: TreeSample.log([TreeSample.key("t1", .tech, 0)], time: now),
            carry: [
                "r1798500000000": [load(.wood, 160), load(.grain, 35)],
                "r1798500000001": [load(.clay, 1)],
            ],
            pin: GrovePin(item: "forge:2", time: now + 4)
        )
    }

    static func load(_ goods: TribeGoods, _ upto: Int) -> GroveLoad {
        GroveLoad(goods: goods, upto: upto)
    }

    static func wire(_ text: String) -> TribeSheet? {
        TribeWire.sheet(Data(text.utf8))
    }

    /// 手機上那個檔的讀法。
    static func phone(_ text: String) -> TribeSheet? {
        (try? JSONDecoder().decode(TribeSaved.self, from: Data(text.utf8)))?.sheet
    }

    /// 雲端檔與手機檔都要讀出同一個答案的，兩條路各讀一次。
    static func both(_ text: String) -> [TribeSheet?] {
        [wire(text), phone(text)]
    }
}

/// 第 4 版的寫與讀：來回一樣、舊檔照讀、比自己新的不讀（LL 規格 2.1、2.2，2.4 第 5 條）。
final class GroveWireTests: XCTestCase {
    private let now = GroveSample.now

    // MARK: 定了不能改的字

    func test寫進檔的字定了不能改() {
        let goods = ["grain", "stone", "pigment", "wood", "hide", "clay"]
        XCTAssertEqual(TribeGoods.allCases.map(\.rawValue), goods)
        let gods = ["earth", "forge", "nameless", "stars", "strength", "wisdom"]
        XCTAssertEqual(TribeGod.allCases.map(\.rawValue).sorted(), gods)
        XCTAssertEqual(TribeWire.formatVersion, 4)
        XCTAssertEqual(TribeSaved.formatVersion, 4)
        XCTAssertEqual(TribeFile.backupName, "tribe.v3-backup.json")
    }

    func test一樣東西的寫法一字不差才認() {
        for god in TribeGod.allCases {
            for tier in 0 ... 5 {
                let text = "\(god.rawValue):\(tier)"
                XCTAssertEqual(GroveItem(text), GroveItem(god: god, tier: tier))
                XCTAssertEqual(GroveItem(text)?.text, text)
            }
        }
        let bad = [
            "", "earth", "earth:", ":2", "earth:6", "earth:-1", "earth:02", "earth:+2", "earth:2 ",
            "Earth:2", "earth:2:1", "moon:1", "t1:2", "earth:2.0",
        ]
        for text in bad {
            XCTAssertNil(GroveItem(text), text)
        }
    }

    func test地上的一塊算哪一樣() {
        XCTAssertEqual(GroveItem(plot: TribeSample.plot("t5", tier: 3))?.text, "strength:3")
        XCTAssertEqual(GroveItem(plot: GroveSample.plot("nameless:1"))?.text, "nameless:1")
        // 小東西、自訂標籤的舊房子、寫壞的都不算
        XCTAssertNil(GroveItem(plot: TribeSample.plot("t1", tier: 0)))
        XCTAssertNil(GroveItem(plot: GroveSample.plot("earth:0")))
        XCTAssertNil(GroveItem(plot: TribeSample.plot("c1", tier: 3)))
        var broken = TribeSample.plot("t1", tier: 1)
        broken.item = "moon:1"
        XCTAssertNil(GroveItem(plot: broken))
    }

    /// 參考答案 logic.js 的 MAIN、SIDE、PAIR。
    func test原價每一排六種各兩次兩種不一樣() {
        let totals = [100, 400, 1000, 1800, 2500]
        for tier in 1 ... 5 {
            var count: [TribeGoods: Int] = [:]
            for god in TribeGod.allCases {
                let base = GroveItem(god: god, tier: tier).base
                XCTAssertEqual(base.count, 2)
                XCTAssertEqual(base.values.reduce(0, +), totals[tier - 1])
                XCTAssertEqual(base[TribeRule.goods(god)], GroveItem.mains[tier - 1])
                for goods in base.keys {
                    count[goods, default: 0] += 1
                }
            }
            XCTAssertEqual(count.count, 6)
            XCTAssertTrue(count.values.allSatisfy { $0 == 2 })
        }
        XCTAssertEqual(GroveItem(god: .earth, tier: 2).base, [.grain: 240, .wood: 160])
        XCTAssertEqual(GroveItem(god: .strength, tier: 5).base, [.hide: 1500, .pigment: 1000])
        XCTAssertEqual(GroveItem(god: .stars, tier: 0).base, [.wood: 50])
    }

    // MARK: 來回

    func test雲端檔備份手機檔來回都一樣() throws {
        let sheet = GroveSample.sheet()
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertEqual(GroveSample.wire(text), sheet)
        let load = #""r1798500000000":[["wood",160],["grain",35]]"#
        for piece in [#""v":4"#, #""item":"earth:2""#, load, #""pin":{"item":"forge:2""#] {
            XCTAssertTrue(text.contains(piece), piece)
        }
        var bare = sheet
        bare.marks = [:]
        XCTAssertEqual(TribeWire.backup(TribeWire.object(sheet)), bare)
        var saved = TribeSaved()
        saved.plots = sheet.plots
        saved.marks = sheet.marks
        saved.nodes = sheet.tree.nodes
        saved.carry = sheet.carry
        saved.pin = sheet.pin
        let data = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode(TribeSaved.self, from: data).sheet, sheet)
        // 手機檔與雲端檔的寫法一樣：手機檔的字拿雲端的讀法讀也是同一份
        XCTAssertEqual(TribeWire.sheet(data), sheet)
    }

    func test沒有新東西的檔不多欄位() throws {
        let plain = TribeSheet(plots: [0: TribeSample.plot("t1", tier: 1)], marks: [0: now])
        let text = try XCTUnwrap(TribeWire.text(plain))
        for word in ["item", "parts", "carry", "pin"] {
            XCTAssertFalse(text.contains(word), word)
        }
    }

    func test備份那一欄帶著每一趟先裝什麼與釘的() {
        let text = #"{"days":{},"lastLine":-1}"#
        var sheet = GroveSample.sheet()
        let next = BackupTribe.spliced(text, sheet: sheet)
        sheet.marks = [:]
        XCTAssertEqual(BackupTribe.sheet(in: next), sheet)
        // 只收過一趟、只按過不釘的也要帶
        for only in [
            TribeSheet(carry: ["r1": [GroveSample.load(.wood, 3)]]),
            TribeSheet(pin: GrovePin(item: "", time: now)),
        ] {
            XCTAssertFalse(only.isEmpty)
            XCTAssertTrue(only.isUntouched)
            let made = BackupTribe.spliced(text, sheet: only)
            XCTAssertNotEqual(made, text)
            XCTAssertEqual(BackupTribe.sheet(in: made), only)
        }
        XCTAssertTrue(TribeSheet().isEmpty)
        XCTAssertFalse(GroveSample.sheet().isUntouched)
    }

    /// 畫面傳進來的時刻帶小數，存進手機、重開也還是小數；備份裡是整毫秒，不能因此整欄不帶。
    func test時刻帶小數照樣插得進備份() throws {
        let text = #"{"days":{},"lastLine":-1}"#
        var want = GroveSample.sheet()
        want.marks = [:]
        var sheet = GroveSample.sheet()
        for index in sheet.plots.keys {
            sheet.plots[index]?.startedAt += 0.25
            sheet.plots[index]?.doneAt? += 0.75
        }
        for key in sheet.tree.nodes.keys {
            sheet.tree.nodes[key]?.time += 0.5
        }
        sheet.pin?.time += 0.5
        let data = try JSONEncoder().encode(TribeSaved(sheet))
        let again = try JSONDecoder().decode(TribeSaved.self, from: data).sheet
        XCTAssertEqual(again.plots[3]?.startedAt, now + 0.25)
        for one in [sheet, again] {
            XCTAssertEqual(BackupTribe.sheet(in: BackupTribe.spliced(text, sheet: one)), want)
        }
        // 只有一個工地的也一樣
        var site = TribeSample.plot("t2", tier: 1, paid: 60)
        site.startedAt += 0.25
        let made = BackupTribe.spliced(text, sheet: TribeSheet(plots: [5: site], marks: [5: now]))
        XCTAssertEqual(BackupTribe.sheet(in: made)?.plots[5]?.startedAt, now)
    }

    // MARK: 整檔不讀、更早的檔

    func test比自己新的第五版整檔不讀() {
        XCTAssertEqual(GroveSample.both(#"{"v":5,"plots":{}}"#), [nil, nil])
        XCTAssertNil(TribeWire.backup(["v": 5, "plots": JSONObject()] as JSONObject))
        XCTAssertNil(BackupTribe.sheet(in: #"{"days":{},"tribe":{"v":5,"plots":{}}}"#))
    }

    /// 1.1.0 (129) 以前只認到 3：新版寫的雲端檔、備份那一欄它整欄不讀，不會照舊價錢夾掉再傳回來。
    func test新版寫的檔丟給只認到三的判斷整檔不讀() throws {
        func oldReads(_ text: String) -> Bool {
            let object = BackupTribe.parsed(text) ?? [:]
            return JSONRead.int(object["v"]).map { $0 <= 3 } ?? false
        }
        XCTAssertFalse(try oldReads(XCTUnwrap(TribeWire.text(GroveSample.sheet()))))
        XCTAssertFalse(try oldReads(XCTUnwrap(TribeWire.text(TribeSheet(marks: [3: now])))))
        XCTAssertTrue(oldReads(GroveSaves.mid))
    }

    func test第三版的檔裡有那兩欄也不看() {
        let more = #""carry":{"r1":[["wood",5]]},"pin":{"item":"earth:2","time":1000}"#
        for sheet in GroveSample.both(#"{"v":3,"plots":{},\#(more)}"#) {
            XCTAssertEqual(sheet, TribeSheet())
        }
        for sheet in GroveSample.both(#"{"v":4,"plots":{},\#(more)}"#) {
            XCTAssertEqual(sheet?.carry, ["r1": [GroveSample.load(.wood, 5)]])
            XCTAssertEqual(sheet?.pin, GrovePin(item: "earth:2", time: 1000))
        }
    }
}
