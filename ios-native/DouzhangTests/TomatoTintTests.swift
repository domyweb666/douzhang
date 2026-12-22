@testable import Douzhang
import SwiftUI
import XCTest

/// 12-15：番茄改成五色（紅、黃、橘、綠、粉），照多米給的色票 V1.1 分兩組：
/// 鮮豔那組給主頁與分析頁、低飽和那組給番茄架。七套主題都用同一組，深色模式也是同一個色碼。
/// 低飽和那組 12-15 換成配色第二版的 A（多米在比較稿上選的）：同色相、壓深，原色都配白字。
/// 舊的存檔值不改：紫畫成粉、藍畫成綠；新加的 green 是綠番茄。
@MainActor
final class TomatoTintTests: XCTestCase {
    private let sets = [TomatoTints.vibrant, TomatoTints.muted]

    private func hexes(_ tints: TomatoTints, dark: Bool) -> [UInt32] {
        TomatoColor.choices.map { LivePlan.hex(tints.rgb($0, dark: dark)) }
    }

    func test鮮豔那組照色票() {
        let expected: [UInt32] = [0xF04438, 0xFFC928, 0xF28B45, 0x83B95A, 0xE99BC0]
        XCTAssertEqual(hexes(.vibrant, dark: false), expected)
        XCTAssertEqual(hexes(.vibrant, dark: true), expected)
    }

    func test低飽和那組照配色第二版的A() {
        let expected: [UInt32] = [0xA54139, 0x8A6D26, 0xAC6230, 0x557343, 0xA4587D]
        XCTAssertEqual(hexes(.muted, dark: false), expected)
        XCTAssertEqual(hexes(.muted, dark: true), expected)
    }

    func test低飽和那組原色都配白字() {
        for color in TomatoColor.choices {
            let body = TomatoTints.muted.rgb(color, dark: false)
            XCTAssertEqual(Tokens.Tomato.onBody(on: body), Tokens.Tomato.onBodyLight, "\(color)")
        }
    }

    func test主頁用鮮豔番茄架用低飽和() {
        XCTAssertEqual(Tokens.Tomato.tints, .vibrant)
        XCTAssertEqual(Tokens.Tomato.muted, .muted)
        XCTAssertNotEqual(TomatoTints.vibrant, TomatoTints.muted)
        XCTAssertEqual(Tokens.Tomato.body(.red, dark: false), RGB(hex: 0xF04438))
    }

    func test兩組淺深模式上面自動挑的字對比都過四點五() {
        for tints in sets {
            for color in TomatoColor.choices {
                for dark in [false, true] {
                    let body = tints.rgb(color, dark: dark)
                    let ratio = body.contrast(Tokens.Tomato.onBody(on: body))
                    XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(color) dark=\(dark) \(ratio)")
                }
            }
        }
    }

    func test方塊上的字淺色白深色深字() {
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.onBodyLight), 0xFFFFFF)
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.onBodyDark), 0x1D1D1F)
    }

    func test存檔的七個字對到五色() {
        XCTAssertEqual(TomatoColor.red.tone, .red)
        XCTAssertEqual(TomatoColor.yellow.tone, .yellow)
        XCTAssertEqual(TomatoColor.orange.tone, .orange)
        XCTAssertEqual(TomatoColor.green.tone, .green)
        XCTAssertEqual(TomatoColor.pink.tone, .pink)
        XCTAssertEqual(TomatoColor.purple.tone, .pink)
        XCTAssertEqual(TomatoColor.blue.tone, .green)
    }

    func test選色那排五顆各一色順序紅黃橘綠粉() {
        XCTAssertEqual(TomatoColor.choices, [.red, .yellow, .orange, .green, .pink])
        XCTAssertEqual(TomatoColor.choices.map(\.tone), TomatoTone.allCases)
    }

    func test舊值跟同一格的新值畫一樣的顏色() {
        for tints in sets {
            XCTAssertEqual(tints.pair(.purple), tints.pair(.pink))
            XCTAssertEqual(tints.pair(.blue), tints.pair(.green))
        }
    }

    func test五色兩兩不一樣兩組也不一樣() {
        for tints in sets {
            XCTAssertEqual(Set(hexes(tints, dark: false)).count, TomatoTone.allCases.count)
        }
        let both = hexes(.vibrant, dark: false) + hexes(.muted, dark: false)
        XCTAssertEqual(Set(both).count, TomatoTone.allCases.count * 2)
    }

    func test每個存檔的字存了讀得回來() throws {
        var state = Store.blank()
        let all = TomatoColor.allCases
        state.settings.types = all.enumerated().map { index, color in
            TagType(id: "c\(index)", name: color.rawValue, len: 25, color: color)
        }
        state.settings.typeId = "c0"
        let read = try StateDecoding.parse(StateEncoding.text(state))
        XCTAssertEqual(read.settings.types.map(\.color), all)
        XCTAssertTrue(read.settings.types.map(\.color).contains(.green))
    }

    /// 先建好共用的那份要跟現算的一樣（效能審查甲5）
    func test先建好的顏色跟色碼一樣() {
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        for tints in sets {
            for color in TomatoColor.allCases {
                let made = UIColor(tints.color(color))
                assertSame(made.resolvedColor(with: light), tints.rgb(color, dark: false))
                assertSame(made.resolvedColor(with: dark), tints.rgb(color, dark: true))
            }
        }
    }

    private func assertSame(_ made: UIColor, _ rgb: RGB) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(made.getRed(&red, green: &green, blue: &blue, alpha: &alpha))
        XCTAssertEqual(Double(red), rgb.red, accuracy: 0.002)
        XCTAssertEqual(Double(green), rgb.green, accuracy: 0.002)
        XCTAssertEqual(Double(blue), rgb.blue, accuracy: 0.002)
    }

    func test換主題番茄色不跟著換() {
        let theme = ThemeState.shared
        let before = theme.palette
        let shown = TomatoColor.choices.map { Tokens.Tomato.body($0, dark: false) }
        let other: ThemeID = before.id == .hongdou ? .qingci : .hongdou
        theme.pick(other)
        defer { theme.endPreview() }
        guard theme.palette.id == other else {
            // 這支模擬器之前買過完整版：pick 會真的選進去，不在這裡動它
            theme.pick(before.id)
            return
        }
        XCTAssertEqual(TomatoColor.choices.map { Tokens.Tomato.body($0, dark: false) }, shown)
        XCTAssertEqual(Tokens.Tomato.tints, .vibrant)
    }
}
