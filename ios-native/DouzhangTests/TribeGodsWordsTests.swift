@testable import Douzhang
import XCTest

/// 「這趟為誰專注」那張半頁的字。一棵樹（LL 規格 4.2）起包先裝下一樣缺的，跟標籤無關：
/// 每列不再寫換幾份與下一樣，不釘的人才寫這個標籤帶哪一種。
final class TribeGodsWordsTests: XCTestCase {
    func test平常只寫神名與一趟幾分() {
        let lines = TagPickLines(name: "工作", len: 45, tribe: TagPickTribe(god: .earth))
        XCTAssertEqual(lines.god, "大地之神")
        XCTAssertEqual(lines.trip, "一趟 45 分")
        XCTAssertEqual(lines.spoken, "工作，大地之神，一趟 45 分")
    }

    func test不釘的人寫這個標籤帶哪一種() {
        let tribe = TagPickTribe(god: .forge, goods: .stone)
        let lines = TagPickLines(name: "工作", len: 45, tribe: tribe)
        XCTAssertEqual(lines.trip, "一趟 45 分，帶石頭")
        XCTAssertTrue(lines.spoken.hasSuffix("一趟 45 分，帶石頭"), lines.spoken)
    }

    func test部落關掉一列只有名字與一趟幾分() {
        let lines = TagPickLines(name: "工作", len: 45, tribe: nil)
        XCTAssertNil(lines.god)
        XCTAssertEqual(lines.trip, "一趟 45 分")
        XCTAssertEqual(lines.spoken, "工作，一趟 45 分")
    }

    func test鉛筆讀屏帶那個標籤的名字() {
        XCTAssertEqual(WordsPixelSheet.godsEdit("工作"), "改工作的名字、顏色、長度")
        XCTAssertEqual(WordsPixelSheet.godsEdit("閱讀"), "改閱讀的名字、顏色、長度")
    }
}
