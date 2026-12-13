@testable import Douzhang
import SwiftUI
import XCTest

/// 12-13：番茄的五色跟著主題換，七套上面一律白字。
/// 換主題的測試用試看（還不知道買了沒時點要買的那套就是試看），不寫進手機，結束就換回。
@MainActor
final class TomatoTintTests: XCTestCase {
    /// WCAG 的相對亮度
    private func luminance(_ rgb: RGB) -> Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(rgb.red) + 0.7152 * linear(rgb.green) + 0.0722 * linear(rgb.blue)
    }

    private func contrast(_ first: RGB, _ second: RGB) -> Double {
        let lighter = max(luminance(first), luminance(second))
        let darker = min(luminance(first), luminance(second))
        return (lighter + 0.05) / (darker + 0.05)
    }

    func test每套主題五色上的白字對比都過四點五() {
        for palette in ThemePalette.all {
            for color in TomatoColor.allCases {
                let body = palette.tomatoes.rgb(color)
                let ratio = contrast(body, Tokens.Tomato.shine)
                XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(palette.id) \(color) \(ratio)")
            }
        }
    }

    func test方塊上的字一律白字() {
        for color in TomatoColor.allCases {
            XCTAssertEqual(Tokens.Tomato.onBody(color), Tokens.Tomato.shine, color.rawValue)
        }
    }

    func test七套的紅都不一樣() {
        let reds = ThemePalette.all.map { LivePlan.hex($0.tomatoes.red) }
        XCTAssertEqual(Set(reds).count, ThemePalette.all.count)
    }

    func test鼠尾草的五色照推薦值() {
        let tints = ThemePalette.sage.tomatoes
        let hexes = TomatoColor.allCases.map { LivePlan.hex(tints.rgb($0)) }
        XCTAssertEqual(hexes, [0xC54D47, 0xAB6330, 0x887330, 0x8665AC, 0xB85185])
    }

    func test換主題後番茄色跟著換換回來也跟著回來() {
        let theme = ThemeState.shared
        let before = theme.palette
        let other: ThemeID = before.id == .hongdou ? .qingci : .hongdou
        XCTAssertEqual(Tokens.Tomato.body(.red), before.tomatoes.red)
        theme.pick(other)
        defer { theme.endPreview() }
        guard theme.palette.id == other else {
            // 這支模擬器之前買過完整版：pick 會真的選進去，不在這裡動它
            theme.pick(before.id)
            return
        }
        let shown = ThemePalette.find(other)
        XCTAssertEqual(Tokens.Tomato.body(.red), shown.tomatoes.red)
        XCTAssertEqual(Tokens.Tomato.body(.purple), shown.tomatoes.purple)
        XCTAssertEqual(Tokens.Tomato.pod, shown.tomatoes.color(.red))
        XCTAssertNotEqual(Tokens.Tomato.body(.red), before.tomatoes.red)
        theme.endPreview()
        XCTAssertEqual(Tokens.Tomato.body(.red), before.tomatoes.red)
    }
}
