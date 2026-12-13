@testable import Douzhang
import SwiftUI
import XCTest

/// 同色分深淺的調色：淺一階往白混、深一階往墨色混；方塊上的字照填色挑白字或深字（不夠才全黑），
/// 每套主題淺深模式都過 4.5。
@MainActor
final class TagShadeTests: XCTestCase {
    private let modes = [false, true]

    private func each(_ check: (ThemePalette, TagTint, Bool) -> Void) {
        for palette in ThemePalette.all {
            for color in TomatoColor.choices {
                for step in 0 ..< TagTint.steps {
                    for dark in modes {
                        check(palette, TagTint(color: color, step: step), dark)
                    }
                }
            }
        }
    }

    func test三階方塊上的字對比都過四點五() {
        each { palette, tint, dark in
            let fill = palette.tomatoes.rgb(tint, dark: dark)
            let ratio = fill.contrast(Tokens.Tomato.onBody(on: fill))
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(palette.id) \(tint) dark=\(dark) \(ratio)")
        }
    }

    func test原色就是那一色() {
        for palette in ThemePalette.all {
            let tints = palette.tomatoes
            for color in TomatoColor.allCases {
                XCTAssertEqual(tints.pair(TagTint(color: color)), tints.pair(color))
            }
        }
    }

    /// 字照填色挑：白字、深字挑對比高的；兩個都不到 4.5 才在白字、全黑字裡挑（12-13 晚上調亮後才有這種色）
    func test字先在白字深字裡挑都不夠才換全黑() {
        let white = Tokens.Tomato.onBodyLight
        let dark = Tokens.Tomato.onBodyDark
        let deep = Tokens.Tomato.onBodyDeep
        each { palette, tint, isDark in
            let fill = palette.tomatoes.rgb(tint, dark: isDark)
            let usual = fill.contrast(white) >= fill.contrast(dark) ? white : dark
            let picked = Tokens.Tomato.onBody(on: fill)
            let note = "\(palette.id) \(tint) dark=\(isDark)"
            if fill.contrast(usual) >= Tokens.Tomato.onBodyMin {
                XCTAssertEqual(picked, usual, note)
            } else {
                let better = fill.contrast(white) >= fill.contrast(deep) ? white : deep
                XCTAssertEqual(picked, better, note)
            }
        }
        // 鼠尾草的工作紫（淺色）白字、深字都不到 4.5，用全黑；娛樂紅照舊深字、藍染紅也是
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0x8A6FD8)), deep)
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0xEC5B3A)), dark)
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0x4E70A0)), white)
    }

    func test淺一階比較亮深一階比較暗() {
        each { palette, tint, dark in
            guard tint.step > 0 else { return }
            let tints = palette.tomatoes
            let base = tints.rgb(tint.color, dark: dark).luminance
            let shown = tints.rgb(tint, dark: dark).luminance
            let note = "\(palette.id) \(tint) dark=\(dark)"
            if tint.step == 1 {
                XCTAssertGreaterThan(shown, base, note)
            } else {
                XCTAssertLessThan(shown, base, note)
            }
        }
    }

    func test輪回第四個跟第一個一樣() {
        let tints = ThemePalette.sage.tomatoes
        XCTAssertEqual(tints.pair(TagTint(color: .red, step: 3)), tints.pair(.red))
        let fifth = TagTint(color: .red, step: 4)
        XCTAssertEqual(tints.pair(fifth), tints.pair(TagTint(color: .red, step: 1)))
    }

    func test先建好的顏色跟算出來的一樣() {
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        each { palette, tint, isDark in
            let tints = palette.tomatoes
            let trait = isDark ? dark : light
            let fill = tints.rgb(tint, dark: isDark)
            let note = "\(palette.id) \(tint) dark=\(isDark)"
            assertSame(UIColor(tints.color(tint)).resolvedColor(with: trait), fill, note)
            let text = Tokens.Tomato.onBody(on: fill)
            assertSame(UIColor(tints.onBody(tint)).resolvedColor(with: trait), text, note)
        }
    }

    private func assertSame(_ made: UIColor, _ rgb: RGB, _ note: String) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(made.getRed(&red, green: &green, blue: &blue, alpha: &alpha), note)
        XCTAssertEqual(Double(red), rgb.red, accuracy: 0.002, note)
        XCTAssertEqual(Double(green), rgb.green, accuracy: 0.002, note)
        XCTAssertEqual(Double(blue), rgb.blue, accuracy: 0.002, note)
    }
}
