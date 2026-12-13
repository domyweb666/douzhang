@testable import Douzhang
import SwiftUI
import XCTest

/// 同色分深淺的調色：淺一階往白混、深一階往墨色混；方塊上的字照填色挑白字或深字，每套主題淺深模式都過 4.5。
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

    func test原色不變字色跟以前一樣淺色白字深色深字() {
        for palette in ThemePalette.all {
            let tints = palette.tomatoes
            for color in TomatoColor.allCases {
                let tint = TagTint(color: color)
                XCTAssertEqual(tints.pair(tint), tints.pair(color), "\(palette.id) \(color)")
                let light = tints.rgb(tint, dark: false)
                let dark = tints.rgb(tint, dark: true)
                XCTAssertEqual(Tokens.Tomato.onBody(on: light), Tokens.Tomato.onBodyLight)
                XCTAssertEqual(Tokens.Tomato.onBody(on: dark), Tokens.Tomato.onBodyDark)
            }
        }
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
