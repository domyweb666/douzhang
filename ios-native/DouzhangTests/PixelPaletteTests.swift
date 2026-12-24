@testable import Douzhang
import XCTest

/// 像素介面的代號：跟著主題換的那一組顏色（七套都拿得到、藕紫照規格表）、幾個定死的尺寸。
/// 規格表在 .vibe/update-feel-1220/DD-介面改版規格.md 第 1 節。
final class PixelPaletteTests: XCTestCase {
    /// 一色的淺色、深色兩個色碼
    private func hexes(_ pair: TintPair) -> [UInt32] {
        [LivePlan.hex(pair.light), LivePlan.hex(pair.dark)]
    }

    /// 其他六套最後一片才配，配之前都是藕紫這一組。配好之後這一條改成逐套對色碼。
    func test七套主題都拿得到一組還沒配的先用藕紫() {
        XCTAssertEqual(ThemeID.allCases.count, 7)
        for id in ThemeID.allCases {
            XCTAssertEqual(PixelPalette.find(id), .plum, id.rawValue)
        }
    }

    func test藕紫的羊皮紙三階照規格表() {
        let plum = PixelPalette.find(.plum)
        XCTAssertEqual(hexes(plum.parch), [0xF4E9CF, 0x2B241D])
        XCTAssertEqual(hexes(plum.parchHi), [0xFBF4E2, 0x3A3128])
        XCTAssertEqual(hexes(plum.parchLo), [0xE6D6AE, 0x1F1A15])
    }

    func test藕紫的主按鈕與選取框照規格表() {
        let plum = PixelPalette.find(.plum)
        XCTAssertEqual(hexes(plum.main), [0x49334F, 0xCDB5D6])
        XCTAssertEqual(hexes(plum.mainHi), [0x6A4E72, 0xE6D6EC])
        XCTAssertEqual(hexes(plum.onMain), [0xFFFFFF, 0x2B1830])
        // 稿子上選著的那一圈跟主按鈕同一個色
        XCTAssertEqual(plum.pick, plum.main)
    }

    func test線寬凸起與土層的尺寸照規格() {
        XCTAssertEqual(Tokens.Pixel.unit, 3)
        XCTAssertEqual(Tokens.Pixel.unitSmall, 2)
        XCTAssertEqual(Tokens.Pixel.depthBig, 5)
        XCTAssertEqual(Tokens.Pixel.depthMid, 4)
        XCTAssertEqual(Tokens.Pixel.depthSmall, 3)
        XCTAssertEqual(Tokens.Pixel.deckTall, 144)
        XCTAssertEqual(Tokens.Pixel.deckSafe, 34)
        XCTAssertEqual([Tokens.Pixel.toggleWide, Tokens.Pixel.toggleTall], [44, 22])
    }

    func test按鈕線裡面都夠手指按() {
        for size in [PixelButtonSize.big, .mid, .small] {
            XCTAssertGreaterThanOrEqual(size.tall, Tokens.Shape.tapMin, "\(size)")
            XCTAssertGreaterThan(size.depth, 0, "\(size)")
        }
        XCTAssertEqual(PixelButtonSize.small.unit, Tokens.Pixel.unitSmall)
        XCTAssertEqual(PixelButtonSize.big.unit, Tokens.Pixel.unit)
    }
}
