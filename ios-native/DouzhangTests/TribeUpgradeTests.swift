@testable import Douzhang
import XCTest

/// 舊版的「每條線蓋了幾棟」換成地塊：預設標籤在前，一棟一塊地，都算付滿。
final class TribeUpgradeTests: XCTestCase {
    private func done(_ typeId: String, _ tier: Int, at time: Millis) -> TribePlot {
        TribePlot(
            typeId: typeId,
            tier: tier,
            paid: TribeRule.cost(tier: tier) ?? 0,
            startedAt: time,
            doneAt: time
        )
    }

    func test照標籤與先後依序放進地塊() {
        let plots = TribeUpgrade.plots(fromBuiltAt: ["t2": [1000, 2000], "t1": [3000]])
        let expected = [
            0: done("t1", 1, at: 3000),
            1: done("t2", 1, at: 1000),
            2: done("t2", 2, at: 2000),
        ]
        XCTAssertEqual(plots, expected)
        XCTAssertEqual(plots[2]?.paid, 300)
        // 升級出來的不用再清理
        XCTAssertEqual(TribeLand.clean(plots), plots)
    }

    func test預設標籤在自訂標籤前面() {
        // 自訂標籤的編號是 t 加毫秒，照字排會插在 t1 與 t2 中間
        let plots = TribeUpgrade.plots(fromBuiltAt: [
            "t1797000000000": [1000],
            "t2": [2000],
            "t1": [3000],
            "": [4000],
        ])
        let order = plots.keys.sorted().compactMap { plots[$0]?.typeId }
        XCTAssertEqual(order, ["t1", "t2", "t1797000000000"])
    }

    func test一條線最多三棟地放不下的不放() {
        let four = TribeUpgrade.plots(fromBuiltAt: ["t3": [1000, 2000, 3000, 4000]])
        XCTAssertEqual(four.keys.sorted(), [0, 1, 2])
        XCTAssertEqual(four[2], done("t3", 3, at: 3000))
        // 現在一條線可以蓋五棟，但舊檔那時最多三棟：給五筆也只放三棟
        XCTAssertEqual(TribeUpgrade.oldTiers, 3)
        let five = TribeUpgrade.plots(fromBuiltAt: ["t3": [1000, 2000, 3000, 4000, 5000]])
        XCTAssertEqual(five, four)
        XCTAssertEqual(five.values.map(\.tier).sorted(), [1, 2, 3])
        // 十三條線各三棟是 39 棟，只有 36 塊地。編號照字排：c1、c10…c13、c2…c9
        var many: [String: [Millis]] = [:]
        for index in 1 ... 13 {
            many["c\(index)"] = [1000, 2000, 3000]
        }
        let full = TribeUpgrade.plots(fromBuiltAt: many)
        XCTAssertEqual(full.keys.sorted(), Array(0 ..< TribeRule.plotCount))
        XCTAssertEqual(full[35]?.typeId, "c8")
        XCTAssertFalse(full.values.contains { $0.typeId == "c9" })
    }

    func test空的還是空的() {
        XCTAssertTrue(TribeUpgrade.plots(fromBuiltAt: [:]).isEmpty)
        XCTAssertTrue(TribeUpgrade.plots(fromBuiltAt: ["t1": []]).isEmpty)
    }
}

/// 多開兩排、多兩棟之前存的擺法（只有編號 0...23、第 1 到 3 棟）：讀寫、合併都跟以前一樣。
final class TribeOldSaveTests: XCTestCase {
    private let base = TribeSample.now

    private func done(_ typeId: String, _ tier: Int, at time: Millis) -> TribePlot {
        TribePlot(
            typeId: typeId,
            tier: tier,
            paid: TribeRule.cost(tier: tier) ?? 0,
            startedAt: time,
            doneAt: time
        )
    }

    /// 舊版存得出來的一份：四排都有東西，有拆掉的記號
    private func old() -> TribeSheet {
        let site = TribePlot(typeId: "t2", tier: 2, paid: 120, startedAt: base + 3, doneAt: nil)
        return TribeSheet(
            plots: [
                0: done("t2", 1, at: base),
                7: done("t1", 0, at: base + 1),
                12: site,
                18: done("t3", 3, at: base + 4),
                23: done("t4", 0, at: base + 5),
            ],
            marks: [0: base, 7: base + 1, 12: base + 3, 18: base + 4, 23: base + 5, 9: base + 6]
        )
    }

    /// 新版才存得出來的一份：只用後面兩排與第 4、5 棟
    private func fresh() -> TribeSheet {
        TribeSheet(
            plots: [
                24: done("t5", 4, at: base + 7),
                29: done("t5", 0, at: base + 8),
                35: done("t5", 5, at: base + 9),
            ],
            marks: [24: base + 7, 29: base + 8, 35: base + 9, 30: base + 2]
        )
    }

    func test舊擺法寫出去讀回來一樣() throws {
        let sheet = old()
        XCTAssertEqual(TribeJoin.settled(sheet), sheet)
        XCTAssertEqual(TribeLand.clean(sheet.plots), sheet.plots)
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertTrue(text.contains(#""v":3"#))
        XCTAssertEqual(TribeWire.sheet(Data(text.utf8)), sheet)
        // 備份檔那一欄
        let column = try XCTUnwrap(TribeWire.json(TribeWire.object(plots: sheet.plots)))
        let object = try JSONSerialization.jsonObject(with: Data(column.utf8))
        XCTAssertEqual(TribeWire.plots(object), sheet.plots)
    }

    func test新的兩排與第四第五棟寫出去讀回來一樣() throws {
        let sheet = fresh()
        let text = try XCTUnwrap(TribeWire.text(sheet))
        XCTAssertTrue(text.contains(#""v":3"#))
        XCTAssertEqual(TribeWire.sheet(Data(text.utf8)), sheet)
    }

    func test舊擺法跟新的兩排合併兩邊都在() {
        let merged = TribeJoin.merged(old(), [fresh()])
        XCTAssertEqual(merged.plots.keys.sorted(), [0, 7, 12, 18, 23, 24, 29, 35])
        for (index, plot) in old().plots {
            XCTAssertEqual(merged.plots[index], plot, "第 \(index) 塊")
        }
        for (index, plot) in fresh().plots {
            XCTAssertEqual(merged.plots[index], plot, "第 \(index) 塊")
        }
        XCTAssertEqual(merged.marks[9], base + 6)
        XCTAssertEqual(merged.marks[30], base + 2)
        XCTAssertEqual(merged, TribeJoin.merged(fresh(), [old()]))
    }
}
