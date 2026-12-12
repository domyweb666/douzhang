@testable import Douzhang
import XCTest

/// 番茄架月檢視（12-13 照抄蒜日子）：週一路往下排、有番茄的週攤開、標題寫哪個月、今天在不在畫面上。
final class RackWeeksTests: XCTestCase {
    private let key = "2026-11-17"

    private func state(_ records: [String: DayRecord]) -> AppState {
        var made = Store.blank()
        made.days = records
        return made
    }

    private func voidDay(_ day: Int) -> DayRecord {
        let voidedAt = Moment.local(2026, 11, day, 10, 7)
        let entry = VoidEntry(voidedAt: voidedAt, typeId: "t1", minute: 7, reason: "", text: "")
        return DayRecord(beans: [], voids: [entry])
    }

    func test從第一筆紀錄那週排到今天那週之後二十週() {
        var october = November.bean(1, 9, 0, len: 25)
        october.start = Moment.local(2026, 10, 20, 9)
        let weeks = RackWeeks.weeks(state(["2026-10-20": November.day(october)]), todayKey: key)
        XCTAssertEqual(weeks.first?.id, "2026-10-19")
        XCTAssertEqual(weeks.last?.id, "2027-04-05")
        XCTAssertEqual(weeks.count, 25)
        XCTAssertEqual(Set(weeks.map(\.days.count)), [7])
        XCTAssertEqual(weeks.first?.days.first?.key, "2026-10-19")
    }

    func test還沒有紀錄從這個月一號那週開始() {
        let weeks = RackWeeks.weeks(state([:]), todayKey: key)
        // 11 月 1 號是星期日，那週從 10 月 26 號開始
        XCTAssertEqual(weeks.first?.id, "2026-10-26")
        XCTAssertFalse(weeks.contains { $0.isOpen })
        XCTAssertEqual(RackWeeks.weeks(state([:]), todayKey: "oops"), [])
    }

    func test有番茄的週攤開不管多舊只有作廢的週收成一行() {
        var made = state([
            "2026-11-03": November.day(November.bean(3, 9, 0, len: 25)),
            "2026-11-10": voidDay(10),
        ])
        var old = November.bean(1, 9, 0, len: 25)
        old.start = Moment.local(2025, 3, 4, 9)
        made.days["2025-03-04"] = November.day(old)
        let weeks = RackWeeks.weeks(made, todayKey: key)
        let byID = Dictionary(uniqueKeysWithValues: weeks.map { ($0.id, $0) })
        XCTAssertEqual(byID["2026-11-02"]?.isOpen, true)
        XCTAssertEqual(byID["2026-11-09"]?.isOpen, false)
        XCTAssertEqual(byID["2025-03-03"]?.isOpen, true)
        // 這週還沒有番茄：照樣收成一行
        XCTAssertEqual(byID["2026-11-16"]?.isOpen, false)
    }

    func test一天的方塊番茄與作廢照開始時刻排顆數不算作廢() {
        var record = voidDay(17)
        record.beans = [
            November.bean(17, 13, 0, len: 30, typeId: "t3"),
            November.bean(17, 9, 0, len: 25),
        ]
        let week = RackWeeks.week(state([key: record]), weekStart: "2026-11-16")
        let day = week.days[1]
        XCTAssertEqual(day.key, key)
        XCTAssertEqual(day.items.map(\.kind), [.bean, .voided, .bean])
        XCTAssertEqual(day.items.map(\.typeId), ["t1", "t1", "t3"])
        XCTAssertEqual(day.beans, 2)
        XCTAssertTrue(week.isOpen)
    }

    func test壞檔裡很舊的日期最多往回排十年讀不懂的鍵不算() {
        var made = state(["oops": November.day(November.bean(17, 9, 0, len: 25))])
        XCTAssertNil(RackWeeks.firstRecord(made))
        made.days["1900-01-01"] = November.day(November.bean(17, 9, 0, len: 25))
        XCTAssertEqual(RackWeeks.firstRecord(made), "1900-01-01")
        let weeks = RackWeeks.weeks(made, todayKey: key)
        XCTAssertEqual(weeks.count, Params.rackWeeksBack + Params.rackWeeksAhead + 1)
    }

    func test今天在畫面上的前面裡面後面() {
        XCTAssertEqual(RackWeeks.place(key, first: "2026-11-16", last: "2026-11-29"), .shown)
        XCTAssertEqual(RackWeeks.place(key, first: key, last: key), .shown)
        XCTAssertEqual(RackWeeks.place(key, first: "2026-11-23", last: "2026-12-06"), .earlier)
        XCTAssertEqual(RackWeeks.place(key, first: "2026-10-26", last: "2026-11-08"), .later)
    }

    func test標題今天在畫面上寫今天不在寫天數最多的月一樣多取早的() {
        XCTAssertEqual(RackWeeks.titleKey(key, first: "2026-11-16", last: "2026-12-13"), key)
        // 10 月 6 天、11 月 8 天
        XCTAssertEqual(
            RackWeeks.titleKey("2026-12-20", first: "2026-10-26", last: "2026-11-08"),
            "2026-11-01"
        )
        // 10 月 6 天、11 月 6 天
        XCTAssertEqual(
            RackWeeks.titleKey("2026-12-20", first: "2026-10-26", last: "2026-11-06"),
            "2026-10-26"
        )
        XCTAssertEqual(RackWeeks.titleKey(key, first: "oops", last: "oops"), "oops")
    }

    func test筆記只露第一行() {
        XCTAssertEqual(RackWeeks.firstLine("先把這段寫完\n再去倒水"), "先把這段寫完")
        XCTAssertEqual(RackWeeks.firstLine("\n\n開頭 30 秒要重剪"), "開頭 30 秒要重剪")
        XCTAssertEqual(RackWeeks.firstLine(""), "")
    }
}

/// 番茄架行事曆畫面上的字。
final class RackWordsTests: XCTestCase {
    func test格子日期一號寫月份面板標題寫月日週幾() {
        XCTAssertEqual(Words.rackCell("2026-12-01"), "12/1")
        XCTAssertEqual(Words.rackCell("2026-12-07"), "7")
        XCTAssertEqual(Words.rackPanelDay("2026-12-11"), "12/11 週五")
        XCTAssertEqual(Words.rackMonth("2026-12-13"), "12月")
        XCTAssertEqual(Words.rackYear("2026-12-13"), "2026")
        XCTAssertEqual(Words.rackHour(8), "08:00")
        XCTAssertEqual(Words.rackHour(14), "14:00")
    }

    func test今天鈕的箭頭指向今天在哪今天在畫面上就只寫今天() {
        XCTAssertEqual(Words.rackTodayLabel(.earlier, vertical: true), "今天 ↑")
        XCTAssertEqual(Words.rackTodayLabel(.later, vertical: false), "今天 →")
        XCTAssertEqual(Words.rackTodayLabel(.shown, vertical: true), "今天")
        XCTAssertEqual(Words.rackTodayA11y(.later, vertical: true), "回到今天，今天在下面")
    }

    func test天檢視方塊第一行時刻加標籤名一行時接在做什麼() {
        let start = Moment.local(2026, 12, 13, 9, 15)
        XCTAssertEqual(Words.rackBlockHead(start, name: "寫稿"), "09:15　寫稿")
        XCTAssertEqual(
            Words.rackBlockHead(start, name: "寫稿", doing: "年終回顧收尾"),
            "09:15　寫稿・年終回顧收尾"
        )
    }

    func test面板一列讀屏念時刻標籤名多長在做什麼與筆記作廢念第幾分鐘() {
        var wrote = November.bean(17, 5, 24, len: 25, flow: 15)
        wrote.doing = "寫稿"
        wrote.clue = "寫完開頭"
        let voidedAt = Moment.local(2026, 11, 17, 10, 7)
        let entry = VoidEntry(voidedAt: voidedAt, typeId: "t1", minute: 7, reason: "卡住", text: "")
        let day = DayRecord(beans: [wrote], voids: [entry])
        XCTAssertEqual(
            Receipt.timeline(day).map { Words.rackRowA11y($0, name: "專注") },
            ["05:24，專注，25 分＋15，寫稿，寫完開頭", "10:00，專注，作廢，第 7 分鐘・卡住"]
        )
        XCTAssertEqual(
            Words.rackVoidNote(minute: 7, reason: "訊息", text: "接電話"),
            "第 7 分鐘・\(Words.notePing)：接電話"
        )
        XCTAssertEqual(Words.rackDayA11y("2026-11-17", beans: 0), "11月17日 星期二")
    }

    func test時間軸一顆讀屏念標籤名長度在做什麼與筆記沒寫的不念() {
        var wrote = November.bean(17, 9, 0, len: 25)
        wrote.doing = "寫第三節"
        wrote.clue = "寫完開頭"
        let items = Receipt.timeline(November.day(wrote, November.bean(17, 10, 0, len: 50)))
        XCTAssertEqual(
            items.map { Words.blockA11y($0, name: "專注") },
            ["專注，25 分，寫第三節，寫完開頭", "專注，50 分"]
        )
    }
}

/// 「在做什麼」帶進時間軸與收據（時間軸主字是標籤名，在做什麼排在長度後面）。
final class DoingTitleTests: XCTestCase {
    func test時間軸與收據都帶著在做什麼作廢也帶() {
        var kept = November.bean(17, 9, 0, len: 25)
        kept.doing = "寫稿"
        let voidedAt = Moment.local(2026, 11, 17, 10, 7)
        var voided = VoidEntry(voidedAt: voidedAt, typeId: "t1", minute: 7, reason: "", text: "")
        voided.doing = "剪片"
        let day = DayRecord(beans: [kept], voids: [voided])
        XCTAssertEqual(Receipt.timeline(day).map(\.doing), ["寫稿", "剪片"])
        XCTAssertEqual(Receipt.rows(day).map(\.doing), ["寫稿", "剪片"])
    }

    func test作廢那行有寫在做什麼就放最前面() {
        XCTAssertEqual(
            Words.voidLine(minute: 7, reason: "卡住", text: "", doing: "寫稿"),
            "寫稿・作廢，第 7 分鐘・卡住"
        )
    }
}
