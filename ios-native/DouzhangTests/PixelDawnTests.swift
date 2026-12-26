@testable import Douzhang
import XCTest

/// 計時中的天色：進度怎麼夾、太陽升到哪、兩個顏色怎麼混。
final class PixelDawnTests: XCTestCase {
    private let art = Tokens.TribeArt.self

    func test進度夾在零到一沒給與壞掉的當平常() {
        XCTAssertEqual(PixelDawn.clamp(nil), 1)
        XCTAssertEqual(PixelDawn.clamp(-1), 0)
        XCTAssertEqual(PixelDawn.clamp(2), 1)
        XCTAssertEqual(PixelDawn.clamp(Double.nan), 1)
        XCTAssertEqual(PixelDawn.clamp(0.25), 0.25)
        XCTAssertEqual(PixelDawn.clamp(Double.infinity), 1)
        XCTAssertEqual(PixelDawn.clamp(-Double.infinity), 0)
    }

    func test太陽從整顆在地平線下升到平常的位置一路不往回掉() {
        let tall = PixelArtScenery.sun.height
        XCTAssertEqual(PixelDawn.sunLift(0, sunHeight: tall), -tall)
        XCTAssertEqual(PixelDawn.sunLift(1, sunHeight: tall), art.sunLift)
        var last = PixelDawn.sunLift(0, sunHeight: tall)
        for step in 0 ... 60 {
            let lift = PixelDawn.sunLift(Double(step) / 60, sunHeight: tall)
            XCTAssertGreaterThanOrEqual(lift, last, "\(step)")
            last = lift
        }
        // 超出範圍、壞掉的進度不當掉：夾住，NaN 當平常
        XCTAssertEqual(PixelDawn.sunLift(-3, sunHeight: tall), -tall)
        XCTAssertEqual(PixelDawn.sunLift(9, sunHeight: tall), art.sunLift)
        XCTAssertEqual(PixelDawn.sunLift(Double.nan, sunHeight: tall), art.sunLift)
        XCTAssertEqual(PixelDawn.sunLift(0, sunHeight: -5), 0)
        XCTAssertEqual(PixelDawn.sunLift(0, sunHeight: Int.max), -art.spriteTall)
    }

    func test兩個顏色照幾成混超出範圍夾住() {
        let from = 0x000000
        let into = 0x204060
        XCTAssertEqual(PixelDawn.mix(from, into, share: 0), from)
        XCTAssertEqual(PixelDawn.mix(from, into, share: 1), into)
        XCTAssertEqual(PixelDawn.mix(from, into, share: 0.5), 0x102030)
        // 往暗的方向也一樣
        XCTAssertEqual(PixelDawn.mix(into, from, share: 0.5), 0x102030)
        XCTAssertEqual(PixelDawn.mix(from, into, share: -4), from)
        XCTAssertEqual(PixelDawn.mix(from, into, share: 7), into)
        XCTAssertEqual(PixelDawn.mix(from, into, share: Double.nan), into)
        // 每個分量都留在 0...255，不會進位到隔壁
        for step in 0 ... 20 {
            let mixed = PixelDawn.mix(0xFF00FF, 0x00FF00, share: Double(step) / 20)
            XCTAssertGreaterThanOrEqual(mixed, 0)
            XCTAssertLessThanOrEqual(mixed, 0xFFFFFF)
        }
    }

    /// 按開始時天色先變暮色（PixelSunup）：深色也只能先變暗，不能亮一下
    func test暮色混的顏色比每個時代的清晨色與平常都暗() {
        let light = { (tint: RGB) -> Double in
            tint.red * 0.299 + tint.green * 0.587 + tint.blue * 0.114
        }
        for era in TribeEra.allCases {
            let look = art.look(era)
            for dark in [false, true] {
                let dusk = light(Tokens.Sunup.dusk.rgb(dark: dark))
                let haze = light(Tokens.Sunup.duskHaze.rgb(dark: dark))
                for tint in [look.sky, look.dawnSky] {
                    XCTAssertLessThan(dusk, light(tint.rgb(dark: dark)), "\(era) \(dark)")
                }
                for tint in [look.haze, look.dawnHaze] {
                    XCTAssertLessThan(haze, light(tint.rgb(dark: dark)), "\(era) \(dark)")
                }
            }
        }
    }

    func test平常的天色跟沒有清晨色的時候一模一樣() {
        for era in TribeEra.allCases {
            let look = art.look(era)
            for dark in [false, true] {
                let usual = look.sky.rgb(dark: dark)
                let early = look.dawnSky.rgb(dark: dark)
                XCTAssertEqual(PixelDawn.tone(early, usual, share: 1), usual)
                XCTAssertEqual(PixelDawn.tone(early, usual, share: 0), early)
                let haze = look.haze.rgb(dark: dark)
                let dim = look.dawnHaze.rgb(dark: dark)
                XCTAssertEqual(PixelDawn.tone(dim, haze, share: PixelDawn.clamp(nil)), haze)
            }
        }
    }
}
