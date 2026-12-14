@testable import Douzhang
import XCTest

/// 計時中的番茄與外圈的顏色（12-13 晚上設計稿 M）：固定綠→黃→紅，停點 0、0.5、0.72、0.87、1，
/// 中間線性混；跟標籤、主題、深淺模式都無關。12-15 色碼換成色票鮮豔那組的綠、黃、橘、紅。「再做一下」那段進度維持 1，一直是紅的。
@MainActor
final class RipeningTests: XCTestCase {
    private let stops: [(Double, UInt32)] = [
        (0, 0x83B95A), (0.5, 0xACBE49), (0.72, 0xFFC928), (0.87, 0xF28B45), (1, 0xF04438),
    ]

    func test停點對到設計稿的色碼() {
        for (progress, hex) in stops {
            XCTAssertEqual(LivePlan.hex(Tokens.Tomato.ripeningRGB(progress)), hex, "\(progress)")
        }
        XCTAssertEqual(Params.ripeStops, stops.map(\.0))
        XCTAssertEqual(Tokens.Tomato.ripeStops.map { LivePlan.hex($0) }, stops.map(\.1))
    }

    func test超出頭尾夾在綠和紅() {
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.ripeningRGB(-1)), 0x83B95A)
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.ripeningRGB(3)), 0xF04438)
    }

    func test兩個停點中間是兩色各一半() {
        for index in 1 ..< stops.count {
            let first = RGB(hex: stops[index - 1].1)
            let second = RGB(hex: stops[index].1)
            let middle = Tokens.Tomato.ripeningRGB((stops[index - 1].0 + stops[index].0) / 2)
            XCTAssertEqual(middle.red, (first.red + second.red) / 2, accuracy: 1e-6)
            XCTAssertEqual(middle.green, (first.green + second.green) / 2, accuracy: 1e-6)
            XCTAssertEqual(middle.blue, (first.blue + second.blue) / 2, accuracy: 1e-6)
        }
    }

    func test每一段裡面每個分量都單調往下一個停點走() {
        for index in 1 ..< stops.count {
            let start = stops[index - 1].0
            let end = stops[index].0
            let samples = (0 ... 20).map { start + (end - start) * Double($0) / 20 }
            let colors = samples.map { Tokens.Tomato.ripeningRGB($0) }
            let channels: [(RGB) -> Double] = [{ $0.red }, { $0.green }, { $0.blue }]
            for channel in channels {
                let values = colors.map { channel($0) }
                let rising = zip(values, values.dropFirst()).allSatisfy { $0 <= $1 + 1e-9 }
                let falling = zip(values, values.dropFirst()).allSatisfy { $0 >= $1 - 1e-9 }
                XCTAssertTrue(rising || falling, "第 \(index) 段 \(values)")
            }
        }
    }

    /// 換主題用試看（不寫進手機），結束就換回；跟 TomatoTintTests 同一個做法
    func test跟標籤和主題無關() {
        let theme = ThemeState.shared
        let before = theme.palette
        let shown = [0, 0.3, 0.6, 0.8, 1].map { Tokens.Tomato.ripeningRGB($0) }
        // 12-15 起頭尾就是鮮豔那組的綠番茄、紅番茄（顏色只講熟了幾成，不看標籤）
        XCTAssertEqual(shown.first, Tokens.Tomato.body(.green, dark: false))
        XCTAssertEqual(shown.last, Tokens.Tomato.body(.red, dark: false))
        let other: ThemeID = before.id == .hongdou ? .qingci : .hongdou
        theme.pick(other)
        defer { theme.endPreview() }
        guard theme.palette.id == other else {
            // 這支模擬器之前買過完整版：pick 會真的選進去，不在這裡動它
            theme.pick(before.id)
            return
        }
        XCTAssertNotEqual(Tokens.Colors.accent, before.accent)
        XCTAssertEqual([0, 0.3, 0.6, 0.8, 1].map { Tokens.Tomato.ripeningRGB($0) }, shown)
    }

    func test再做一下那段維持全紅() {
        let base = Moment.local(2026, 11, 17, 9)
        let rang = base + 25 * Moment.minute
        let focusing = Machine.start(Store.blank(), now: base)
        let flowed = Machine.flow(focusing, now: rang + Moment.minute, minutes: 15).current
        let progress = Grow.progress(flowed, now: rang + 10 * Moment.minute)
        XCTAssertEqual(progress, 1)
        XCTAssertEqual(LivePlan.hex(Tokens.Tomato.ripeningRGB(progress)), 0xF04438)
    }
}
