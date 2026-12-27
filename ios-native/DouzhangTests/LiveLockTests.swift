import CoreText
@testable import Douzhang
import XCTest

/// 鎖定畫面那張卡「夜裡的營火」：多寫的那幾句、更新前的舊卡、抄進擴充的格子圖與色碼、點陣數字的字型。
final class LiveLockTests: XCTestCase {
    private let base = Moment.local(2026, 12, 27, 9)
    private let minute = Moment.minute
    private let grids = [
        LiveCampGrid.fire, LiveCampGrid.fireAlt, LiveCampGrid.villager,
        LiveCampGrid.villagerRaise, LiveCampGrid.farmer, LiveCampGrid.farmerRaise,
    ]

    private func focusing() -> AppState {
        Machine.start(Store.blank(), now: base)
    }

    // MARK: 多寫的那幾句

    func test專注中寫走完換幾份到了寫打開來收下() {
        let card = LivePlan.card(focusing(), now: base + minute, gain: 45)
        XCTAssertEqual(card.lockNote(for: .focus), "專注中，走完換 45 份")
        XCTAssertEqual(card.lockNote(for: .bell), card.lenText)
        XCTAssertEqual(card.lockHeadline(for: .bell), Words.liveRipe)
        XCTAssertEqual(card.lockTail(for: .bell), "+45 份，打開來收下")
        XCTAssertEqual(card.lockTail(for: .focus), "")
        XCTAssertEqual(card.lockTail(for: .idle), "")
    }

    func test換不到東西就不寫份數() {
        let card = LivePlan.card(focusing(), now: base + minute)
        XCTAssertEqual(card.lockNote(for: .focus), Words.liveFocusing)
        XCTAssertEqual(card.lockTail(for: .bell), Words.liveOpen)
    }

    func test休息完寫再來一趟休息中照動態島那一句() {
        let state = Machine.keep(focusing(), now: base + 25 * minute, text: "")
        let card = LivePlan.card(state, now: base + 26 * minute)
        XCTAssertEqual(card.lockNote(for: .rest), Words.liveResting)
        XCTAssertEqual(card.lockHeadline(for: .rest), card.headline(for: .rest))
        XCTAssertEqual(card.lockNote(for: .idle), Words.restDone)
        XCTAssertEqual(card.lockHeadline(for: .idle), Words.liveAgain)
    }

    func test動態島那幾句沒變() {
        let card = LivePlan.card(focusing(), now: base + minute, gain: 45)
        XCTAssertEqual(card.note(for: .focus), "")
        XCTAssertEqual(card.note(for: .bell), "")
        XCTAssertEqual(card.headline(for: .idle), card.lenText)
    }

    func test更新前的舊卡沒有那幾句照樣讀得進來() throws {
        let card = LivePlan.card(focusing(), now: base)
        let data = try JSONEncoder().encode(card)
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNotNil(old.removeValue(forKey: "lines"))
        let stored = try JSONSerialization.data(withJSONObject: old)
        let loaded = try JSONDecoder().decode(LiveCard.self, from: stored)
        XCTAssertNil(loaded.lines)
        XCTAssertEqual(loaded.lockNote(for: .focus), "")
        XCTAssertEqual(loaded.lockTail(for: .bell), "")
        XCTAssertEqual(loaded.lockHeadline(for: .idle), loaded.lenText)
    }

    func test滿一小時的倒數多兩個字() {
        var card = LivePlan.card(focusing(), now: base)
        XCTAssertFalse(card.timerHasHours)
        XCTAssertEqual(card.timerTemplate, "00:00")
        card.startAt = card.endAt?.addingTimeInterval(-Params.msPerHour / Params.msPerSecond)
        XCTAssertTrue(card.timerHasHours)
        XCTAssertEqual(card.timerTemplate, "0:00:00")
    }

    // MARK: 抄進擴充的格子圖與色碼

    func test營火與村民的格子跟app的一樣() {
        XCTAssertEqual(LiveCampGrid.fire, PixelArtScenery.campfire.rows)
        XCTAssertEqual(LiveCampGrid.fireAlt, PixelArtScenery.campfireAlt.rows)
        XCTAssertEqual(LiveCampGrid.villager, PixelArtSpirits.villager.rows)
        XCTAssertEqual(LiveCampGrid.villagerRaise, PixelArtPoses.villagerRaise.rows)
        XCTAssertEqual(LiveCampGrid.farmer, PixelArtSpirits.farmer.rows)
        XCTAssertEqual(LiveCampGrid.farmerRaise, PixelArtPoses.farmerRaise.rows)
    }

    func test格子用到的字都有顏色而且是色盤淺色那一組() throws {
        let keys = Set(grids.joined().joined()).subtracting(["."])
        XCTAssertEqual(Set(LiveTokens.campInks.keys), keys)
        for key in keys {
            let pair = try XCTUnwrap(Tokens.TribeArt.palette[key], String(key))
            XCTAssertEqual(LiveTokens.campInks[key], LivePlan.hex(pair.light), String(key))
        }
    }

    func test營火那一組放得進卡片左邊還留得下倒數() {
        // 最窄的手機 375 點寬，卡片大約 353 點（系統兩邊各讓 11 點左右）；倒數「00:00」34 格、一格 5 點
        let narrowest: CGFloat = 353
        let digits = CGFloat(WidgetGridMath.width(WidgetGridMath.digitRows("00:00"))) * 5
        let camp = narrowest - LockCamp.wide - LiveTokens.campTrail
        XCTAssertGreaterThanOrEqual(camp - LiveTokens.lockLead, digits)
        XCTAssertGreaterThanOrEqual(camp - LiveTokens.lockLead, LiveTokens.barWide)
        XCTAssertGreaterThanOrEqual(camp - LiveTokens.lockLead, LiveTokens.startWide)
    }

    // MARK: 點陣數字的字型（Shared/PixelDigits.ttf，scripts/make_digit_font.py 做的）

    func test字型裡每個字的格子跟點陣數字同一份() throws {
        let tall = try XCTUnwrap(PixelDigitArt.glyphs["0"]).count
        // 字級等於幾格高：一格剛好一點
        let font = CTFontCreateWithName(LiveTokens.digitFont as CFString, CGFloat(tall), nil)
        XCTAssertEqual(CTFontCopyPostScriptName(font) as String, LiveTokens.digitFont)
        XCTAssertEqual(CTFontGetAscent(font), CGFloat(tall), accuracy: 0.001)
        XCTAssertEqual(CTFontGetDescent(font), 0, accuracy: 0.001)
        for key in "0123456789:" {
            let rows = try XCTUnwrap(PixelDigitArt.glyphs[key])
            var chars = Array(String(key).utf16)
            var glyphs = [CGGlyph](repeating: 0, count: chars.count)
            XCTAssertTrue(CTFontGetGlyphsForCharacters(font, &chars, &glyphs, chars.count))
            let path = CTFontCreatePathForGlyph(font, glyphs[0], nil)
            for (row, line) in rows.enumerated() {
                for (col, mark) in line.enumerated() {
                    let point = CGPoint(x: CGFloat(col) + 0.5, y: CGFloat(tall - row) - 0.5)
                    let lit = path?.contains(point) ?? false
                    XCTAssertEqual(lit, mark == "#", "\(key) 第 \(row) 列第 \(col) 格")
                }
            }
            let advance = CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, nil, 1)
            let wide = CGFloat(WidgetGridMath.width(rows) + WidgetTokens.digitGap)
            XCTAssertEqual(CGFloat(advance), wide, accuracy: 0.001, String(key))
        }
    }

    func test擴充裡帶著字型檔自己的設定檔也有列() throws {
        let plugins = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let live = try XCTUnwrap(Bundle(url: plugins.appendingPathComponent("DouzhangLive.appex")))
        let listed = live.object(forInfoDictionaryKey: "UIAppFonts") as? [String]
        XCTAssertEqual(listed, ["PixelDigits.ttf"])
        XCTAssertNotNil(live.url(forResource: "PixelDigits", withExtension: "ttf"))
        let inApp = Bundle.main.object(forInfoDictionaryKey: "UIAppFonts") as? [String]
        XCTAssertEqual(inApp, ["PixelDigits.ttf"])
    }
}
