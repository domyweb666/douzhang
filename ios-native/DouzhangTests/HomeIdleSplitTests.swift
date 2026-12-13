@testable import Douzhang
import XCTest

/// 12-13 首頁 A 版：待機那頁下面先留給番茄堆，上面的字放不下時才縮番茄堆，最少留 pileMin。
/// 高度是扣掉安全區的頁高；上面那塊含 pageTop、那句、大時間。
final class HomeIdleSplitTests: XCTestCase {
    private let shutter = Tokens.Home.start
    /// 預設字級：pageTop 40 ＋那句 44 ＋間距 12 ＋大時間約 79
    private let top: CGFloat = 175

    private func room(_ height: CGFloat, top: CGFloat) -> CGFloat {
        HomeIdleStack.pileRoom(height: height, shutter: shutter, top: top)
    }

    func test一般手機番茄堆佔四成多() {
        // iPhone 17：874 扣掉上 62 下 34
        let height: CGFloat = 778
        XCTAssertEqual(room(height, top: top), height * Tokens.Home.pileShare, accuracy: 0.01)
    }

    func test開始鈕中心大約在螢幕正中() {
        // iPhone 17：安全區上緣 62，螢幕高 874
        let pile = room(778, top: top)
        let center = 62 + 778 - pile - shutter / 2
        XCTAssertEqual(center, 874 / 2, accuracy: 20)
    }

    func test小手機先讓上面的字放得下() {
        // SE：667 扣掉上 20，下面沒有
        let height: CGFloat = 647
        let pile = room(height, top: top)
        XCTAssertLessThan(pile, height * Tokens.Home.pileShare)
        XCTAssertLessThanOrEqual(top + Tokens.Home.topBreath * 2 + shutter + pile, height + 0.01)
        XCTAssertGreaterThan(pile, Tokens.Home.pileMin)
    }

    func test字放大到放不下時番茄堆最少留原本那麼高() {
        XCTAssertEqual(room(647, top: 360), Tokens.Home.pileMin)
    }

    func test大手機番茄堆跟著變高() {
        // Pro Max：932 扣掉上 62 下 34
        XCTAssertGreaterThan(room(836, top: top), room(778, top: top))
    }

    func test開始鈕比原本小() {
        XCTAssertLessThan(Tokens.Home.start, DomyTokens.Size.heroButton)
    }
}
