@testable import Douzhang
import XCTest

/// 番茄大小：面積跟分鐘走，太短太長夾住。
final class BeanSizeTests: XCTestCase {
    func test番茄大小跟分鐘走太小太大夾住() {
        let base = Params.beanRadius
        XCTAssertEqual(base, 28)
        XCTAssertEqual(BeanSize.radius(minutes: 25), base, accuracy: 1e-9)
        let sixty = base * (60.0 / 25.0).squareRoot()
        XCTAssertEqual(BeanSize.radius(minutes: 60), sixty, accuracy: 1e-9)
        XCTAssertGreaterThan(BeanSize.radius(minutes: 60), BeanSize.radius(minutes: 15))
        // 5 分與測試顆都不會小到看不見
        XCTAssertEqual(BeanSize.radius(minutes: 5), base * 0.5, accuracy: 1e-9)
        // 刻度最長的 90 分還沒碰到上限
        let ninety = base * (90.0 / 25.0).squareRoot()
        XCTAssertEqual(BeanSize.radius(minutes: 90), ninety, accuracy: 1e-9)
        // 匯入的舊檔再長也不會撐爆
        XCTAssertEqual(BeanSize.radius(minutes: 200), base * 1.9, accuracy: 1e-9)
    }

    func test刻度上每一格長度的番茄都比前一格大最短的幾格一樣小() {
        let sizes = Params.typeLengths.map { BeanSize.radius(minutes: $0) }
        let smallest = BeanSize.radius(minutes: 1)
        for index in 1 ..< sizes.count {
            if sizes[index] > smallest {
                XCTAssertGreaterThan(sizes[index], sizes[index - 1])
            } else {
                // 太小會看不見：最短的幾格夾在下限
                XCTAssertEqual(sizes[index], smallest)
            }
        }
        XCTAssertGreaterThan(BeanSize.radius(minutes: 7), smallest)
    }
}
