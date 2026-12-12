@testable import Douzhang
import XCTest

/// 主題：八套、茄紫免費；沒買只能試看不存，離開就換回；退款或找不到回茄紫；清除所有資料回茄紫。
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

    func test八套茄紫第一而且名字都不一樣() {
        XCTAssertEqual(ThemePalette.all.map(\.id), ThemeID.allCases)
        XCTAssertEqual(ThemePalette.all.first?.id, .qiezi)
        let names = ThemePalette.all.map(\.name)
        XCTAssertEqual(Set(names).count, 8)
        XCTAssertEqual(names.first, "茄紫")
        XCTAssertFalse(ThemePalette.all.contains { $0.note.isEmpty })
    }

    func test存在手機上的字不改改了她選過的就忘了() {
        XCTAssertEqual(ThemeState.storageKey, "theme")
        let stored = ["qiezi", "sage", "hongdou", "qingci", "lanran", "shibing", "yuni", "shuimo"]
        XCTAssertEqual(ThemeID.allCases.map(\.rawValue), stored)
    }

    func test只有茄紫免費() {
        XCTAssertTrue(ThemeRule.canApply(.qiezi, status: .notOwned))
        XCTAssertTrue(ThemeRule.canApply(.qiezi, status: .unknown))
        for id in ThemeID.allCases where id != .qiezi {
            XCTAssertFalse(ThemeRule.canApply(id, status: .notOwned))
            XCTAssertFalse(ThemeRule.canApply(id, status: .unknown))
            XCTAssertTrue(ThemeRule.canApply(id, status: .owned))
        }
    }

    func test沒選過是茄紫() throws {
        let (theme, _) = try fresh()
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertEqual(theme.selected, .qiezi)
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
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertNil(theme.previewing)
    }

    func test試看中點回免費的就是正式選了() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.notOwned)
        theme.pick(.shuimo)
        theme.pick(.qiezi)
        XCTAssertNil(theme.previewing)
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertEqual(defaults.string(forKey: ThemeState.storageKey), "qiezi")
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

    func test沒買或退款畫面回茄紫選的留著買回來自己回來() throws {
        let (_, defaults) = try fresh()
        defaults.set("hongdou", forKey: ThemeState.storageKey)
        let theme = ThemeState(defaults: defaults)
        // 還不知道買了沒：照選的畫，不先閃茄紫
        XCTAssertEqual(theme.palette.id, .hongdou)
        theme.setStatus(.notOwned)
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertEqual(theme.selected, .hongdou)
        theme.setStatus(.owned)
        XCTAssertEqual(theme.palette.id, .hongdou)
    }

    func test找不到的主題回茄紫() throws {
        let (_, defaults) = try fresh()
        defaults.set("nope", forKey: ThemeState.storageKey)
        let theme = ThemeState(defaults: defaults)
        theme.setStatus(.owned)
        XCTAssertEqual(theme.selected, .qiezi)
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertEqual(ThemeID(stored: nil), .qiezi)
        XCTAssertEqual(ThemeID(stored: "Sage"), .qiezi)
    }

    func test清除所有資料回茄紫() throws {
        let (theme, defaults) = try fresh()
        theme.setStatus(.owned)
        theme.pick(.yuni)
        XCTAssertEqual(theme.palette.id, .yuni)
        theme.reset()
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertNil(defaults.string(forKey: ThemeState.storageKey))
        XCTAssertNil(theme.previewing)
    }

    func test清除時正在試看也回茄紫() throws {
        let (theme, _) = try fresh()
        theme.setStatus(.notOwned)
        theme.pick(.qingci)
        theme.reset()
        XCTAssertEqual(theme.palette.id, .qiezi)
        XCTAssertNil(theme.previewing)
    }

    func test畫面的顏色讀的是現在那套() {
        let shared = ThemeState.shared
        XCTAssertEqual(Tokens.Colors.accent, shared.palette.accent)
        XCTAssertEqual(Tokens.Colors.background, shared.palette.background)
    }
}
