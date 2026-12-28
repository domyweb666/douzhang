@testable import Douzhang
import XCTest

/// 設定裡「新功能」那一頁列哪幾版（WhatsNewNotes.history）。
final class WhatsNewHistoryTests: XCTestCase {
    func test新的版本排在上面() {
        let pages = WhatsNewNotes.history(in: ["1.9.0": ["甲"], "1.10.0": ["乙"], "1.2": ["丙"]])
        XCTAssertEqual(pages.map(\.version), ["1.10.0", "1.9.0", "1.2"])
        XCTAssertEqual(pages.first?.lines, ["乙"])
    }

    func test沒有字或版本號看不懂的不列() {
        let pages = WhatsNewNotes.history(in: [
            "1.0.0": [" "],
            "1.1.0": [],
            "新版": ["甲"],
            "1.2.0": ["乙"],
        ])
        XCTAssertEqual(pages.map(\.version), ["1.2.0"])
    }

    func test真的那一份列得出東西() {
        XCTAssertFalse(WhatsNewNotes.history().isEmpty)
    }
}
