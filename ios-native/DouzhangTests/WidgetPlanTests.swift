@testable import Douzhang
import XCTest

/// 桌面與鎖定畫面的小工具：app 寫給它的那一包寫什麼、每一刻畫哪一種、時間軸排哪幾刻。
final class WidgetPlanTests: XCTestCase {
    private let base = Moment.local(2026, 12, 25, 9)
    private let minute = Moment.minute

    private func date(_ time: Millis) -> Date {
        Date(timeIntervalSince1970: time / Params.msPerSecond)
    }

    private func focusing(_ state: AppState = Store.blank()) -> AppState {
        Machine.start(state, now: base)
    }

    /// 25 分那一趟在到點那一刻收下，進休息
    private func resting() -> AppState {
        Machine.keep(focusing(), now: base + 25 * minute, text: "")
    }

    // MARK: 今天多久

    func test今天還沒做過不寫數字也沒有開始以外的東西() {
        let pack = WidgetPlan.pack(Store.blank(), now: base)
        XCTAssertNil(pack.today)
        XCTAssertEqual(pack.face(at: date(base)), .idle(starts: true))
        XCTAssertEqual(pack.moments(from: date(base)), [date(base)])
        XCTAssertEqual(pack.line(.idle(starts: true), today: nil), Words.appName)
    }

    func test不滿一小時寫分鐘數後面接分() throws {
        let until = date(base + 60 * minute)
        let today = try XCTUnwrap(WidgetPlan.today(minutes: 20, trips: 1, until: until))
        XCTAssertEqual(today.digits, "20")
        XCTAssertTrue(today.hasUnit)
        XCTAssertEqual(today.long, Words.duration(20))
        XCTAssertEqual(today.trips, Words.beansCount(1))
    }

    func test滿一小時寫幾比幾分鐘補零() throws {
        let until = date(base)
        let long = try XCTUnwrap(WidgetPlan.today(minutes: 80, trips: 3, until: until))
        XCTAssertEqual(long.digits, "1:20")
        XCTAssertFalse(long.hasUnit)
        let even = try XCTUnwrap(WidgetPlan.today(minutes: 65, trips: 3, until: until))
        XCTAssertEqual(even.digits, "1:05")
        XCTAssertNil(WidgetPlan.today(minutes: 0, trips: 0, until: until))
    }

    func test收下一趟今天就有數字過了半夜當成還沒做() throws {
        let now = base + 26 * minute
        let pack = WidgetPlan.pack(resting(), now: now)
        let today = try XCTUnwrap(pack.today)
        XCTAssertEqual(today.digits, "25")
        XCTAssertEqual(today.trips, Words.beansCount(1))
        XCTAssertEqual(today.until, date(Moment.local(2026, 12, 26, 0)))
        XCTAssertEqual(pack.shownToday(at: date(now)), today)
        XCTAssertNil(pack.shownToday(at: today.until))
        XCTAssertTrue(pack.moments(from: date(now)).contains(today.until))
    }

    // MARK: 每一刻畫哪一種

    func test專注中剩幾分往上取整到點換成到了() throws {
        let state = focusing()
        let run = try XCTUnwrap(state.focusRun)
        let pack = WidgetPlan.pack(state, now: base)
        XCTAssertEqual(pack.face(at: date(base)), .focus(left: 25, part: 0))
        // 剩 23 分 10 秒寫 24
        let late = date(run.endAt - 23 * minute - 10 * Params.msPerSecond)
        guard case let .focus(left, part) = pack.face(at: late) else {
            return XCTFail("到點前應該是專注中")
        }
        XCTAssertEqual(left, 24)
        XCTAssertGreaterThan(part, 0)
        XCTAssertLessThan(part, 1)
        XCTAssertEqual(pack.face(at: date(run.endAt)), .ripe)
        XCTAssertEqual(pack.doingLine, pack.card.name)
    }

    func test專注中一分鐘排一筆每一筆剛好少一分最後一筆是到了() throws {
        let state = focusing()
        let run = try XCTUnwrap(state.focusRun)
        let pack = WidgetPlan.pack(state, now: base + 30 * Params.msPerSecond)
        let moments = pack.moments(from: date(base + 30 * Params.msPerSecond))
        // 現在、剩 24 到剩 1 各一筆、到點
        XCTAssertEqual(moments.count, 26)
        XCTAssertEqual(moments, moments.sorted())
        let faces = moments.map { pack.face(at: $0) }
        XCTAssertEqual(faces.last, .ripe)
        for (index, face) in faces.dropFirst().dropLast().enumerated() {
            guard case let .focus(left, _) = face else {
                return XCTFail("第 \(index) 筆應該是專注中")
            }
            XCTAssertEqual(left, 24 - index)
        }
        XCTAssertEqual(moments.last, date(run.endAt))
    }

    func test休息中照還沒開始畫而且不放開始鈕休息完才放() throws {
        let state = resting()
        let rest = try XCTUnwrap(state.restRun)
        let end = try XCTUnwrap(rest.endAt)
        let now = base + 26 * minute
        let pack = WidgetPlan.pack(state, now: now)
        XCTAssertEqual(pack.face(at: date(now)), .idle(starts: false))
        XCTAssertEqual(pack.face(at: date(end)), .idle(starts: !pack.card.autoNext))
        XCTAssertTrue(pack.moments(from: date(now)).contains(date(end)))
    }

    // MARK: 字與色碼

    func test還讀不到那一包時先用的字與色碼跟從Tokens抄的一樣() {
        XCTAssertEqual(WidgetPack.blank.words, WidgetPlan.words())
        XCTAssertEqual(WidgetPack.blank.inks, WidgetPlan.inks())
        XCTAssertEqual(WidgetPack.blank.card.name, Words.appName)
        XCTAssertEqual(WidgetPack.blank.card.words.ripe, Words.liveRipe)
        XCTAssertEqual(WidgetPack.blank.face(at: .now), .idle(starts: false))
    }

    func test營火用到的字都有顏色鎖定畫面的濃淡也都有() {
        let keys = WidgetGridMath.keys(LogoFireGrid.lit)
        let inks = WidgetPlan.inks().fire
        for key in keys {
            XCTAssertNotNil(inks[String(key)], String(key))
            // 墨色的外框在鎖定畫面不畫，其他都要有濃淡
            if key != "k" {
                XCTAssertNotNil(WidgetTokens.monoLevels[key], String(key))
            }
        }
        XCTAssertEqual(LogoFireGrid.lit.count, LogoFireGrid.litAlt.count)
        XCTAssertEqual(WidgetGridMath.width(LogoFireGrid.lit), LogoFireArt.lit.width)
    }

    func test營火放進框裡置中不超出去() {
        let fire = LogoFireArt.lit
        for scale in [2.0, 3.0] as [CGFloat] {
            for side in [Tokens.RackMenu.logo, Tokens.ZenLayout.tomatoMax] {
                let size = CGSize(width: side, height: side)
                let spot = LogoFireArt.spot(fire, size: size, displayScale: scale)
                let full = Int((side * scale).rounded())
                XCTAssertGreaterThanOrEqual(spot.unit, 1)
                XCTAssertGreaterThanOrEqual(spot.x, 0, "\(side)")
                XCTAssertGreaterThanOrEqual(spot.y, 0, "\(side)")
                XCTAssertLessThanOrEqual(spot.x + fire.width * spot.unit, full, "\(side)")
                XCTAssertLessThanOrEqual(spot.y + fire.height * spot.unit, full, "\(side)")
            }
        }
    }

    func test點陣數字拼出來的寬高跟app那一套一樣() {
        for text in ["1:20", "24", "5"] {
            let rows = WidgetGridMath.digitRows(text)
            let sprite = PixelDigitMath.sprite(text)
            XCTAssertEqual(WidgetGridMath.width(rows), sprite.width, text)
            XCTAssertEqual(rows.count, sprite.height, text)
        }
        XCTAssertEqual(WidgetTokens.digitGap, Tokens.Pixel.digitGap)
    }
}
