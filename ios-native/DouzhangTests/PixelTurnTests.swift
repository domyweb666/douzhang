@testable import Douzhang
import XCTest

/// 收下之後換頁：每一塊第幾秒幾成濃、離原位幾點，太陽的位置怎麼補（弧線與字的基本算式在 PixelStrollTests）。
final class PixelTurnTests: XCTestCase {
    func test新的那一頁一開始就點得到舊的淡到沒有() {
        for part in [PixelTurn.Part.words, .stock] {
            XCTAssertEqual(PixelTurn.look(part, at: 0).opacity, Tokens.Turn.faintest)
            XCTAssertEqual(PixelTurn.look(part, at: PixelTurn.ends(part)), PixelTurn.Look())
        }
        for part in [PixelTurn.Part.bell, .today, .deck] {
            XCTAssertEqual(PixelTurn.look(part, at: 0), PixelTurn.Look())
            XCTAssertEqual(PixelTurn.look(part, at: PixelTurn.ends(part)).opacity, 0)
        }
    }

    func test物資條從上面滑下來今天那條往下掉() {
        XCTAssertEqual(PixelTurn.look(.stock, at: 0).drop, -Tokens.Turn.stockRise)
        XCTAssertEqual(PixelTurn.look(.today, at: 1).drop, Tokens.Turn.todayDrop)
        var before = -Tokens.Turn.stockRise
        for past in KneelSample.ticks(to: 0.4, from: 0) {
            let drop = PixelTurn.look(.stock, at: past).drop
            // 一次動一整點，不回頭
            XCTAssertEqual(drop, drop.rounded())
            XCTAssertGreaterThanOrEqual(drop, before)
            before = drop
        }
        XCTAssertEqual(before, 0)
    }

    func test每一塊停在最後一格之後不再變都比太陽早停() {
        for part in PixelTurn.Part.allCases {
            let last = PixelTurn.look(part, at: PixelTurn.ends(part))
            XCTAssertLessThan(PixelTurn.ends(part), Tokens.Turn.over)
            for past in [PixelTurn.ends(part) + 0.01, 1, 5, .infinity] {
                XCTAssertEqual(PixelTurn.look(part, at: past), last, "\(part) \(past)")
            }
        }
        XCTAssertEqual(PixelTurn.sun(Tokens.Turn.over), 1)
    }

    func test太陽的位置兩頭剛好對上中間一像素一像素走() {
        XCTAssertEqual(PixelTurn.mix(120, 40, share: 0), 120)
        XCTAssertEqual(PixelTurn.mix(120, 40, share: 1), 40)
        XCTAssertEqual(PixelTurn.mix(120, 40, share: 0.5), 80)
        XCTAssertEqual(PixelTurn.mix(120, 40, share: 7), 40)
        XCTAssertEqual(PixelTurn.mix(120, 40, share: .nan), 40)
    }

    func test定格那一格太陽升到一半物資條滑到一半() {
        XCTAssertEqual(PixelTurn.sun(PixelTurn.pose(.words)), 0.5, accuracy: 0.001)
        XCTAssertEqual(PixelTurn.look(.words, at: PixelTurn.pose(.words)), PixelTurn.Look())
        let drop = PixelTurn.look(.stock, at: PixelTurn.pose(.stock)).drop
        XCTAssertEqual(drop, -Tokens.Turn.stockRise / 2, accuracy: 1)
    }
}
