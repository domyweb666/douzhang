@testable import Douzhang
import XCTest

/// 匯出表格的內容：欄位照實、特殊字元、空資料、跨午夜、防公式。
final class TableRuleTests: XCTestCase {
    private let night = Moment.local(2026, 11, 1, 23, 50)
    private let head = Words.tableHeads.joined(separator: ",")

    private func bean(_ start: Millis?, doing: String = "", clue: String = "") -> Bean {
        Bean(
            keptAt: night + 40 * Moment.minute,
            typeId: "t1",
            len: 25,
            clue: clue,
            notes: [],
            pings: [],
            flow: 0,
            start: start,
            id: "r1",
            doing: doing
        )
    }

    private func state(_ day: DayRecord, key: String = "2026-11-01") -> AppState {
        var state = Store.blank()
        state.days[key] = day
        return state
    }

    /// 拿掉 BOM 與欄名之後剩下的。
    private func body(_ state: AppState) -> String {
        String(TableRule.text(state).dropFirst((TableRule.byteMark + head).count + 1))
    }

    private var tag: String {
        Store.defaultType.name
    }

    func test沒有紀錄只有欄名而且開頭是BOM() {
        let text = TableRule.text(Store.blank())
        XCTAssertEqual(text, "\u{FEFF}" + head + "\r\n")
        XCTAssertEqual(Array(Data(text.utf8).prefix(3)), [0xEF, 0xBB, 0xBF])
    }

    func test收下的一趟跨午夜照實寫兩天() {
        let kept = bean(night, doing: "寫第三章", clue: "明天接著寫")
        let want = "2026-11-01,2026-11-01 23:50,2026-11-02 00:15,25,\(tag),"
            + "寫第三章,明天接著寫,收下,,,\r\n"
        XCTAssertEqual(body(state(DayRecord(beans: [kept]))), want)
    }

    func test延長的算進分鐘與結束() {
        var kept = bean(Moment.local(2026, 11, 1, 9))
        kept.flow = 15
        let want = "2026-11-01,2026-11-01 09:00,2026-11-01 09:40,40,\(tag),,,收下,,,\r\n"
        XCTAssertEqual(body(state(DayRecord(beans: [kept]))), want)
    }

    func test作廢寫原因與那一行() {
        let start = Moment.local(2026, 11, 1, 9)
        var entry = VoidEntry(
            voidedAt: start + 8 * Moment.minute,
            typeId: "t1",
            minute: 8,
            reason: "有人找",
            text: "接電話"
        )
        entry.start = start
        entry.pings = ["小美", ""]
        let want = "2026-11-01,2026-11-01 09:00,2026-11-01 09:08,8,\(tag),"
            + ",接電話,作廢,有人找,,小美；沒寫字\r\n"
        XCTAssertEqual(body(state(DayRecord(voids: [entry]))), want)
    }

    func test很舊的沒存開始與標籤就留空() {
        var old = bean(nil)
        old.typeId = ""
        let want = "2026-11-01,,,25,,,,收下,,,\r\n"
        XCTAssertEqual(body(state(DayRecord(beans: [old]))), want)
    }

    func test時刻照那一趟的時區() {
        var kept = bean(0)
        kept.zone = "Asia/Tokyo"
        let text = body(state(DayRecord(beans: [kept]), key: "1970-01-01"))
        XCTAssertTrue(text.hasPrefix("1970-01-01,1970-01-01 09:00,1970-01-01 09:25,"))
    }

    func test收下與作廢照開始的先後排() {
        let early = Moment.local(2026, 11, 1, 8)
        let gone = VoidEntry(
            voidedAt: early + 6 * Moment.minute,
            typeId: "t1",
            minute: 6,
            reason: "",
            text: ""
        )
        let day = DayRecord(beans: [bean(night), bean(early - Moment.minute)], voids: [gone])
        let lines = body(state(day)).components(separatedBy: "\r\n").dropLast()
        let kinds = lines.map { $0.contains(Words.tableVoided) }
        XCTAssertEqual(kinds, [false, true, false])
    }

    // MARK: 特殊字元

    func test逗號引號換行整格包起來() {
        XCTAssertEqual(TableRule.cell("寫稿"), "寫稿")
        XCTAssertEqual(TableRule.cell("甲,乙"), "\"甲,乙\"")
        XCTAssertEqual(TableRule.cell("他說\"好\""), "\"他說\"\"好\"\"\"")
        XCTAssertEqual(TableRule.cell("一\n二"), "\"一\n二\"")
        // CRLF 在 Swift 是一個字元；引號後面黏組合符號也一樣
        XCTAssertEqual(TableRule.cell("一\r\n二"), "\"一\r\n二\"")
        XCTAssertEqual(TableRule.cell("\"\u{301}"), "\"\"\"\u{301}\"")
    }

    func test像公式的開頭前面加一撇() {
        for head in ["=", "+", "-", "@", "＝", "＋", "－", "＠", "\t"] {
            XCTAssertEqual(TableRule.plain(head + "1+1"), "'" + head + "1+1")
        }
        XCTAssertEqual(TableRule.plain(" =1+1"), "' =1+1")
        XCTAssertEqual(TableRule.plain("=\u{338}1"), "'=\u{338}1")
        XCTAssertEqual(TableRule.plain("讀書-第三章"), "讀書-第三章")
        XCTAssertEqual(TableRule.plain(""), "")
    }

    func test使用者打的每一格都防公式() {
        var kept = bean(night, doing: "=A1", clue: "@人")
        kept.notes = ["+加"]
        kept.pings = ["-減"]
        kept.typeId = "mine"
        var gone = VoidEntry(
            voidedAt: night,
            typeId: "mine",
            minute: 5,
            reason: "=R",
            text: "=T"
        )
        gone.doing = "=D"
        var full = state(DayRecord(beans: [kept], voids: [gone]))
        full.settings.types.append(TagType(id: "mine", name: "=N", len: 25, color: .red))
        let text = body(full)
        for want in [",'=N,", ",'=A1,", ",'@人,", ",'+加,", ",'-減\r\n", ",'=D,", ",'=T,", ",'=R,"] {
            XCTAssertTrue(text.contains(want), want)
        }
    }

    func test怪數字不會當掉() {
        var kept = bean(night)
        kept.len = 1e300
        kept.start = nil
        XCTAssertTrue(body(state(DayRecord(beans: [kept]))).contains("e+300"))
    }

    func test檔名是軟體名加日期() {
        XCTAssertEqual(Words.tableFile("2026-11-01"), "\(Words.appName)紀錄-2026-11-01.csv")
    }
}
