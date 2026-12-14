@testable import Douzhang
import SwiftUI
import XCTest

/// 主題：七套（照蒜日子）、藕紫免費；沒買只能試看不存，離開就換回；退款或找不到（含舊版的茄紫）回藕紫；
/// 清除所有資料回藕紫。
/// 每個測試用自己的 UserDefaults，不碰 app 正在用的那份（ThemeState.shared）。
@MainActor
final class ThemeTests: XCTestCase {
    private let suite = "ThemeTests"

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
        super.tearDown()
    }

    private func fresh() throws -> (ThemeState, UserDefaults) {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return (ThemeState(defaults: defaults), defaults)
    }

    func test七套藕紫第一而且名字都不一樣() {
        XCTAssertEqual(ThemePalette.all.map(\.id), ThemeID.allCases)
        XCTAssertEqual(ThemePalette.all.first?.id, .plum)
        let names = ThemePalette.all.map(\.name)
        XCTAssertEqual(Set(names).count, 7)
        XCTAssertEqual(names, ["藕紫", "紅豆湯", "青瓷", "藍染", "柿餅", "芋泥", "水墨"])
        XCTAssertFalse(ThemePalette.all.contains { $0.note.isEmpty })
    }

    func test存在手機上的字不改改了她選過的就忘了() {
        XCTAssertEqual(ThemeState.storageKey, "theme")
        let stored = ["plum", "hongdou", "qingci", "lanran", "shibing", "yuni", "shuimo"]
        XCTAssertEqual(ThemeID.allCases.map(\.rawValue), stored)
    }

    func test只有藕紫免費() {
        XCTAssertEqual(ThemeRule.free, .plum)
        XCTAssertTrue(ThemeRule.canApply(.plum, status: .notOwned))
        XCTAssertTrue(ThemeRule.canApply(.plum, status: .unknown))
        for id in ThemeID.allCases where id != .plum {
            XCTAssertFalse(ThemeRule.canApply(id, status: .notOwned))
            XCTAssertFalse(ThemeRule.canApply(id, status: .unknown))
            XCTAssertTrue(ThemeRule.canApply(id, status: .owned))
        }
    }

    func test沒選過是藕紫() throws {
        let (theme, _) = try fresh()
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertEqual(theme.selected, .plum)
        XCTAssertNil(theme.previewing)
    }

    func test沒買點了只試看不存離開就換回() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.notOwned)
        theme.pick(.hongdou)
        XCTAssertEqual(theme.palette.id, .hongdou)
        XCTAssertEqual(theme.previewing, .hongdou)
        XCTAssertNil(defaults.string(forKey: ThemeState.storageKey))
        theme.endPreview()
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertNil(theme.previewing)
    }

    func test試看中點回免費的就是正式選了() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.notOwned)
        theme.pick(.shuimo)
        theme.pick(.plum)
        XCTAssertNil(theme.previewing)
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertEqual(defaults.string(forKey: ThemeState.storageKey), "plum")
    }

    func test買了點了就存下次打開照舊() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.owned)
        theme.pick(.lanran)
        XCTAssertNil(theme.previewing)
        XCTAssertEqual(defaults.string(forKey: ThemeState.storageKey), "lanran")
        let again = ThemeState(defaults: defaults)
        again.setStatus(.owned)
        XCTAssertEqual(again.palette.id, .lanran)
    }

    func test沒買或退款畫面回藕紫選的留著買回來自己回來() throws {
        let (_, defaults) = try fresh()
        defaults.set("hongdou", forKey: ThemeState.storageKey)
        let theme = ThemeState(defaults: defaults)
        // 還不知道買了沒：照選的畫，不先閃藕紫
        XCTAssertEqual(theme.palette.id, .hongdou)
        theme.setStatus(.notOwned)
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertEqual(theme.selected, .hongdou)
        theme.setStatus(.owned)
        XCTAssertEqual(theme.palette.id, .hongdou)
    }

    func test找不到的主題回藕紫() throws {
        let (_, defaults) = try fresh()
        defaults.set("nope", forKey: ThemeState.storageKey)
        let theme = ThemeState(defaults: defaults)
        theme.setStatus(.owned)
        XCTAssertEqual(theme.selected, .plum)
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertEqual(ThemeID(stored: nil), .plum)
        XCTAssertEqual(ThemeID(stored: "Plum"), .plum)
        XCTAssertEqual(ThemeID(stored: "sage"), .plum)
        XCTAssertEqual(ThemeID(stored: "qiezi"), .plum)
    }

    func test清除所有資料回藕紫() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.owned)
        theme.pick(.yuni)
        XCTAssertEqual(theme.palette.id, .yuni)
        theme.reset()
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertNil(defaults.string(forKey: ThemeState.storageKey))
        XCTAssertNil(theme.previewing)
    }

    func test清除時正在試看也回藕紫() throws {
        let (theme, _) = try fresh()
        theme.setStatus(.notOwned)
        theme.pick(.qingci)
        theme.reset()
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertNil(theme.previewing)
    }

    func test畫面的顏色讀的是現在那套() {
        let shared = ThemeState.shared
        XCTAssertEqual(Tokens.Colors.accent, shared.palette.accent)
        XCTAssertEqual(Tokens.Colors.background, shared.palette.background)
    }

    /// 12-15 多米給的色票 V1.1：淺色的六個值照抄
    func test藕紫淺色六個值照色票() {
        let plum = ThemePalette.plum
        let light = UITraitCollection(userInterfaceStyle: .light)
        let pairs: [(Color, UInt32)] = [
            (plum.accent, 0x49334F), (plum.background, 0xF6F3ED), (plum.card, 0xFFFFFF),
            (plum.textPrimary, 0x262426), (plum.textSecondary, 0x85828A),
            (plum.separator, 0xE8E3DB),
        ]
        for (color, hex) in pairs {
            let made = UIColor(color).resolvedColor(with: light)
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            XCTAssertTrue(made.getRed(&red, green: &green, blue: &blue, alpha: nil))
            let rgb = RGB(red: Double(red), green: Double(green), blue: Double(blue))
            XCTAssertEqual(LivePlan.hex(rgb), hex, String(hex, radix: 16))
        }
    }

    func test舊版存的茄紫打開是藕紫() throws {
        let (_, defaults) = try fresh()
        defaults.set("qiezi", forKey: ThemeState.storageKey)
        let theme = ThemeState(defaults: defaults)
        theme.setStatus(.notOwned)
        XCTAssertEqual(theme.selected, .plum)
        XCTAssertEqual(theme.palette.id, .plum)
        XCTAssertNil(theme.previewing)
    }
}
