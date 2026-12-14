@testable import Douzhang
import SwiftUI
import XCTest

/// 同色分深淺的調色：淺一階往白混、深一階往墨色混；方塊上的字照填色挑白字或深字（不夠才全黑），
/// 鮮豔、低飽和兩組淺深模式都過 4.5。
@MainActor
final class TagShadeTests: XCTestCase {
    private let modes = [false, true]
    private let sets = [("鮮豔", TomatoTints.vibrant), ("低飽和", TomatoTints.muted)]

    private func each(_ check: (String, TomatoTints, TagTint, Bool) -> Void) {
        for (name, tints) in sets {
            for color in TomatoColor.choices {
                for step in 0 ..< TagTint.steps {
                    for dark in modes {
                        check(name, tints, TagTint(color: color, step: step), dark)
                    }
                }
            }
        }
    }

    func test三階方塊上的字對比都過四點五() {
        each { name, tints, tint, dark in
            let fill = tints.rgb(tint, dark: dark)
            let ratio = fill.contrast(Tokens.Tomato.onBody(on: fill))
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(name) \(tint) dark=\(dark) \(ratio)")
        }
    }

    func test原色就是那一色() {
        for (_, tints) in sets {
            for color in TomatoColor.allCases {
                XCTAssertEqual(tints.pair(TagTint(color: color)), tints.pair(color))
            }
        }
    }

    /// 字照填色挑：白字、深字挑對比高的；兩個都不到 4.5 才在白字、全黑字裡挑
    func test字先在白字深字裡挑都不夠才換全黑() {
        let white = Tokens.Tomato.onBodyLight
        let dark = Tokens.Tomato.onBodyDark
        let deep = Tokens.Tomato.onBodyDeep
        each { name, tints, tint, isDark in
            let fill = tints.rgb(tint, dark: isDark)
            let usual = fill.contrast(white) >= fill.contrast(dark) ? white : dark
            let picked = Tokens.Tomato.onBody(on: fill)
            let note = "\(name) \(tint) dark=\(isDark)"
            if fill.contrast(usual) >= Tokens.Tomato.onBodyMin {
                XCTAssertEqual(picked, usual, note)
            } else {
                let better = fill.contrast(white) >= fill.contrast(deep) ? white : deep
                XCTAssertEqual(picked, better, note)
            }
        }
        // #A96857 白字 4.37、深字 3.85 都不到 4.5，用全黑；#B49A5C 配深字；#7D5047 夠暗配白字
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0xA96857)), deep)
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0xB49A5C)), dark)
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0x7D5047)), white)
        // 番茄架的磚紅配白字，它的淺一階配深字
        XCTAssertEqual(Tokens.Tomato.onBody(on: RGB(hex: 0xA54139)), white)
        let lighter = TomatoTints.muted.rgb(TagTint(color: .red, step: 1), dark: false)
        XCTAssertEqual(Tokens.Tomato.onBody(on: lighter), dark)
    }

    func test淺一階比較亮深一階比較暗() {
        each { name, tints, tint, dark in
            guard tint.step > 0 else { return }
            let base = tints.rgb(tint.color, dark: dark).luminance
            let shown = tints.rgb(tint, dark: dark).luminance
            let note = "\(name) \(tint) dark=\(dark)"
            if tint.step == 1 {
                XCTAssertGreaterThan(shown, base, note)
            } else {
                XCTAssertLessThan(shown, base, note)
            }
        }
    }

    func test輪回第四個跟第一個一樣() {
        let tints = TomatoTints.vibrant
        XCTAssertEqual(tints.pair(TagTint(color: .red, step: 3)), tints.pair(.red))
        let fifth = TagTint(color: .red, step: 4)
        XCTAssertEqual(tints.pair(fifth), tints.pair(TagTint(color: .red, step: 1)))
    }

    func test先建好的顏色跟算出來的一樣() {
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        each { name, tints, tint, isDark in
            let trait = isDark ? dark : light
            let fill = tints.rgb(tint, dark: isDark)
            let note = "\(name) \(tint) dark=\(isDark)"
            assertSame(UIColor(tints.color(tint)).resolvedColor(with: trait), fill, note)
            let text = Tokens.Tomato.onBody(on: fill)
            assertSame(UIColor(tints.onBody(tint)).resolvedColor(with: trait), text, note)
        }
    }

    func test番茄架拿的是低飽和那組() {
        let light = UITraitCollection(userInterfaceStyle: .light)
        let tint = TagTint(color: .green)
        let made = UIColor(Tokens.Tomato.mutedFill(tint)).resolvedColor(with: light)
        assertSame(made, RGB(hex: 0x557343), "番茄架的綠")
        let text = UIColor(Tokens.Tomato.onMuted(tint)).resolvedColor(with: light)
        assertSame(text, Tokens.Tomato.onBodyLight, "番茄架綠方塊上的字")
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
