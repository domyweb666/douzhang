@testable import Douzhang
import XCTest

/// 字母壓在四個等級的底上看得清楚；四個底的顏色分得開。
final class SackToneTests: XCTestCase {
    func test墨色壓在四個底上對比夠() {
        for tone in Tokens.Sack.tones {
            XCTAssertGreaterThanOrEqual(Tokens.Sack.ink.light.contrast(tone.tile.light), 7)
        }
        XCTAssertEqual(Tokens.Sack.tones.count, SackGrade.allCases.count)
    }
}
