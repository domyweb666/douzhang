@testable import Douzhang
import XCTest

/// 六種物資的顏色：淺色外觀看得出外面那圈線，深色外觀看得出三階紙；兩兩分得開。
final class TokensGroveTests: XCTestCase {
    private let palette = PixelPalette.plum

    func test淺色外觀每一色跟線的對比都過三() {
        for goods in TribeGoods.allCases {
            let ratio = Tokens.Goods.tint(goods).light.contrast(Tokens.Pixel.lineTint.light)
            XCTAssertGreaterThanOrEqual(ratio, 3, "\(goods) \(ratio)")
        }
    }

    func test深色外觀每一色跟三階紙的對比都過三() {
        for goods in TribeGoods.allCases {
            for paper in [palette.parch, palette.parchHi, palette.parchLo] {
                let ratio = Tokens.Goods.tint(goods).dark.contrast(paper.dark)
                XCTAssertGreaterThanOrEqual(ratio, 3, "\(goods) \(ratio)")
            }
        }
    }

    func test進度條的線壓在空的那一段上兩種外觀都過三() {
        for isDark in [false, true] {
            let line = Tokens.Pixel.lineTint.rgb(dark: isDark)
            XCTAssertGreaterThanOrEqual(line.contrast(palette.parchLo.rgb(dark: isDark)), 3)
        }
    }

    /// 格子的名字與小字壓在四種底上
    func test格子的字壓在每一種底上都過四點五() {
        let page = Tokens.GrovePage.self
        let floors = [page.builtTint, page.readyTint, page.shutTint, palette.parchHi]
        for isDark in [false, true] {
            for floor in floors {
                for ink in [Tokens.Pixel.inkTint, Tokens.Pixel.inkSubTint] {
                    let ratio = ink.rgb(dark: isDark).contrast(floor.rgb(dark: isDark))
                    XCTAssertGreaterThanOrEqual(ratio, 4.5, "dark=\(isDark) \(ratio)")
                }
            }
        }
    }

    func test蓋得起的金框壓在整頁的底上都過三() {
        for isDark in [false, true] {
            let edge = Tokens.GrovePage.readyEdgeTint.rgb(dark: isDark)
            XCTAssertGreaterThanOrEqual(edge.contrast(palette.parch.rgb(dark: isDark)), 3)
        }
    }

    func test六色兩兩分得開() {
        let all = TribeGoods.allCases
        for isDark in [false, true] {
            for (index, one) in all.enumerated() {
                for two in all[(index + 1)...] {
                    let gap = distance(
                        Tokens.Goods.tint(one).rgb(dark: isDark),
                        Tokens.Goods.tint(two).rgb(dark: isDark)
                    )
                    XCTAssertGreaterThan(gap, 0.2, "\(one) \(two) dark=\(isDark)")
                }
            }
        }
    }

    private func distance(_ one: RGB, _ two: RGB) -> Double {
        let red = one.red - two.red
        let green = one.green - two.green
        let blue = one.blue - two.blue
        return (red * red + green * green + blue * blue).squareRoot()
    }
}
