@testable import Douzhang
import XCTest

/// 倉庫的「蓋得起」要兩種物資都夠才寫（LL 規格 1.3）：每一列只看自己那種，另一種可能還差。
final class TribeStoreGoodsTests: XCTestCase {
    /// 下一樣釘農田：穀子 60、陶土 40。
    private func rows(_ amounts: [String: Int]) -> [CellarStock] {
        let shot = Tribe.snapshot(
            TreeSample.state(amounts),
            plots: [:],
            pin: GrovePin(item: "earth:1", time: TribeSample.now),
            now: TribeSample.now
        )
        return CellarStock.rows(shot, gains: [:], minutes: [:])
    }

    private func lines(_ amounts: [String: Int]) -> [String] {
        rows(amounts).map { WordsStore.spoken($0, span: .thisWeek) }
    }

    func test只有一種夠不寫蓋得起() {
        for line in lines(["t1": 500, TreeSample.custom: 10]) {
            XCTAssertFalse(line.contains("蓋得起"), line)
        }
        for line in lines(["t1": 500]) {
            XCTAssertFalse(line.contains("蓋得起"), line)
        }
    }

    func test兩種都夠兩列都寫蓋得起() {
        let found = lines(["t1": 60, TreeSample.custom: 40])
        XCTAssertEqual(found.count, 2)
        for line in found {
            XCTAssertTrue(line.contains("蓋得起農田了"), line)
        }
    }
}
