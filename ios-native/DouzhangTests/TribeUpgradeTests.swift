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
        XCTAssertEqual(plots[2]?.paid, 900)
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
        // 九條線各三棟是 27 棟，只有 24 塊地
        var many: [String: [Millis]] = [:]
        for index in 1 ... 9 {
            many["c\(index)"] = [1000, 2000, 3000]
        }
        let full = TribeUpgrade.plots(fromBuiltAt: many)
        XCTAssertEqual(full.keys.sorted(), Array(0 ..< TribeRule.plotCount))
        XCTAssertEqual(full[23]?.typeId, "c8")
    }

    func test空的還是空的() {
        XCTAssertTrue(TribeUpgrade.plots(fromBuiltAt: [:]).isEmpty)
        XCTAssertTrue(TribeUpgrade.plots(fromBuiltAt: ["t1": []]).isEmpty)
    }
}
