@testable import Douzhang
import SwiftUI
import XCTest

/// 12-13：番茄改成四色，每套主題一組（淺色、深色各一個值），跟著主題與深淺模式換。
/// 12-13 晚上換成設計稿 M 調亮的那組：深色值是淺色值往白混 22%；方塊上的字照填色自動挑（K 的規則）。
/// 舊的五個存檔值不改，畫面上對到四色之一；新加的 blue 是生活那色。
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

    func test四色淺深模式上面自動挑的字對比都過四點五() {
        for palette in ThemePalette.all {
            for color in TomatoColor.choices {
                for dark in [false, true] {
                    let body = palette.tomatoes.rgb(color, dark: dark)
                    let ratio = contrast(body, Tokens.Tomato.onBody(on: body))
                    let note = "\(palette.id) \(color) dark=\(dark) \(ratio)"
                    XCTAssertGreaterThanOrEqual(ratio, 4.5, note)
                }
            }
        }
    }

    func test深色值是淺色值往白混二成二() {
        for palette in ThemePalette.all {
            for color in TomatoColor.choices {
                let pair = palette.tomatoes.pair(color)
                let mixed = Grow.ripeColor(0.22, unripe: pair.light, ripe: Tokens.Tomato.shine)
                let note = "\(palette.id) \(color)"
                XCTAssertEqual(pair.dark.red, mixed.red, accuracy: 0.6 / 255, note)
                XCTAssertEqual(pair.dark.green, mixed.green, accuracy: 0.6 / 255, note)
                XCTAssertEqual(pair.dark.blue, mixed.blue, accuracy: 0.6 / 255, note)
            }
        }
    }

    func test方塊上的字淺色白深色深字() {
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.onBodyLight), 0xFFFFFF)
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.onBodyDark), 0x1D1D1F)
    }

    func test舊的五個值對到四色() {
        XCTAssertEqual(TomatoColor.red.tone, .play)
        XCTAssertEqual(TomatoColor.orange.tone, .play)
        XCTAssertEqual(TomatoColor.yellow.tone, .rest)
        XCTAssertEqual(TomatoColor.purple.tone, .work)
        XCTAssertEqual(TomatoColor.pink.tone, .work)
        XCTAssertEqual(TomatoColor.blue.tone, .life)
    }

    func test選色那排四顆各一色順序工作生活娛樂休息() {
        XCTAssertEqual(TomatoColor.choices.map(\.tone), TomatoTone.allCases)
    }

    func test舊值跟同一格的新值畫一樣的顏色() {
        for palette in ThemePalette.all {
            let tints = palette.tomatoes
            XCTAssertEqual(tints.pair(.orange), tints.pair(.red), palette.id.rawValue)
            XCTAssertEqual(tints.pair(.pink), tints.pair(.purple), palette.id.rawValue)
        }
    }

    func test鼠尾草四色是設計稿M調亮那組() {
        let tints = ThemePalette.sage.tomatoes
        let light = TomatoColor.choices.map { LivePlan.hex(tints.rgb($0, dark: false)) }
        let dark = TomatoColor.choices.map { LivePlan.hex(tints.rgb($0, dark: true)) }
        XCTAssertEqual(light, [0x8A6FD8, 0x3F8FE8, 0xEC5B3A, 0xEDB02A])
        XCTAssertEqual(dark, [0xA48FE1, 0x69A8ED, 0xF07F65, 0xF1C159])
    }

    func test七套的娛樂色都不一樣() {
        let plays = ThemePalette.all.map { LivePlan.hex($0.tomatoes.play.light) }
        XCTAssertEqual(Set(plays).count, ThemePalette.all.count)
    }

    func test新的生活色存了讀得回來舊的五個字也照原樣讀回() throws {
        var state = Store.blank()
        for (index, color) in TomatoColor.allCases.enumerated() where index < 5 {
            state.settings.types[index].color = color
        }
        state.settings.types[0].color = .blue
        let read = try StateDecoding.parse(StateEncoding.text(state))
        XCTAssertEqual(read.settings.types.map(\.color), state.settings.types.map(\.color))
        XCTAssertEqual(read.settings.types[0].color, .blue)
    }

    func test換主題後番茄色跟著換換回來也跟著回來() {
        let theme = ThemeState.shared
        let before = theme.palette
        let other: ThemeID = before.id == .hongdou ? .qingci : .hongdou
        XCTAssertEqual(Tokens.Tomato.body(.red, dark: false), before.tomatoes.play.light)
        theme.pick(other)
        defer { theme.endPreview() }
        guard theme.palette.id == other else {
            // 這支模擬器之前買過完整版：pick 會真的選進去，不在這裡動它
            theme.pick(before.id)
            return
        }
        let shown = ThemePalette.find(other)
        XCTAssertEqual(Tokens.Tomato.body(.red, dark: false), shown.tomatoes.play.light)
        XCTAssertEqual(Tokens.Tomato.body(.purple, dark: true), shown.tomatoes.work.dark)
        XCTAssertNotEqual(Tokens.Tomato.body(.red, dark: false), before.tomatoes.play.light)
        theme.endPreview()
        XCTAssertEqual(Tokens.Tomato.body(.red, dark: false), before.tomatoes.play.light)
    }
}
