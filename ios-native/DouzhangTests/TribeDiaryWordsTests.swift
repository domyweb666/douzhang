@testable import Douzhang
import XCTest

/// 日記的字：沒有的不寫 0，對不上帳就少寫半句。
final class TribeDiaryWordsTests: XCTestCase {
    func test這一週的標題寫幾月() {
        XCTAssertEqual(WordsDiary.weekTitle("2026-12-25"), "12 月，這一週")
    }

    func test標頭右邊幾趟換到幾份() {
        let full = WordsDiary.daySum(trips: 2, got: 90, isVoidOnly: false)
        XCTAssertEqual(full, "2 趟，換到 90 份")
        XCTAssertEqual(WordsDiary.daySum(trips: 2, got: nil, isVoidOnly: false), "2 趟")
        XCTAssertEqual(WordsDiary.daySum(trips: 2, got: 0, isVoidOnly: false), "2 趟")
    }

    func test只有作廢與只有部落的事() {
        XCTAssertEqual(WordsDiary.daySum(trips: 0, got: nil, isVoidOnly: true), "沒有收下的")
        XCTAssertNil(WordsDiary.daySum(trips: 0, got: nil, isVoidOnly: false))
    }

    func test標頭的日子() {
        XCTAssertEqual(WordsDiary.dayDigits("2026-12-05"), "12/5")
        XCTAssertEqual(WordsDiary.dayName("2026-12-25", todayKey: "2026-12-25"), "星期五，今天")
        XCTAssertEqual(WordsDiary.dayName("2026-12-23", todayKey: "2026-12-25"), "星期三")
        XCTAssertEqual(
            WordsDiary.daySpoken("2026-12-23", todayKey: "2026-12-25", sum: "1 趟"),
            "12月23日，星期三，1 趟"
        )
    }

    func test學會什麼() {
        let tech = TreeKey.node(TreeNode(typeId: "t2", branch: .tech, row: 0))
        let house = TreeKey.node(TreeNode(typeId: "t2", branch: .learn, row: 0))
        XCTAssertFalse(WordsDiary.learned(tech).contains("的蓋法"))
        XCTAssertTrue(WordsDiary.learned(house).hasSuffix("的蓋法」"))
        XCTAssertEqual(WordsDiary.learned(.join(.plow)), "學會「犁」")
    }

    func test最新一趟下面的現況() {
        let goods = TribeRule.goods(.earth)
        let name = WordsTribe.goodsName(goods)
        let ahead = WordsDiary.status(goods: goods, balance: 145, name: "水井", lack: 155)
        XCTAssertEqual(ahead, "\(name) 145 份，水井還差 155 份")
        let ready = WordsDiary.status(goods: goods, balance: 300, name: "水井", lack: 0)
        XCTAssertEqual(ready, "\(name) 300 份，蓋得起水井了")
        let used = WordsDiary.status(goods: goods, balance: 0, name: "水井", lack: 300)
        XCTAssertEqual(used, "水井還差 300 份")
    }

    func test讀屏念一趟() {
        let bare = WordsDiary.tripSpoken(time: "16:46", tag: "工作", doing: "", got: nil)
        XCTAssertEqual(bare, "16:46，工作")
        XCTAssertEqual(WordsDiary.stickerCount(8, of: 17), "8/17")
        XCTAssertEqual(WordsDiary.sticker(["三種顏色"]), "拿到貼紙：三種顏色")
        XCTAssertEqual(WordsDiary.sticker(["三種顏色", "一輪"]), "拿到貼紙：三種顏色、一輪")
    }
}

/// 這一週七格、最新的一趟（Core/DiaryWeek.swift）。2026 年 11 月 18 日是星期三。
final class TribeDiaryWeekTests: XCTestCase {
    private func state(_ count: Int, day: Int) -> AppState {
        let beans = (0 ..< count).map { November.bean(day, 8 + $0, 0, len: 25, typeId: "t1") }
        return TribeSample.oneDay(beans, day: day)
    }

    func test七格從星期一到星期日() {
        let cells = DiaryWeek.cells(state(2, day: 18), todayKey: Sample.key(18))
        XCTAssertEqual(cells.map(\.key), (16 ... 22).map { Sample.key($0) })
        XCTAssertEqual(cells.map(\.weekday), Array(0 ... 6))
        XCTAssertEqual(cells.filter(\.isToday).map(\.key), [Sample.key(18)])
        XCTAssertEqual(cells.map(\.trips), [0, 0, 2, 0, 0, 0, 0])
        XCTAssertEqual(DiaryWeek.tallest(cells), 2)
    }

    func test疊不下的寫還有幾趟() {
        let cells = DiaryWeek.cells(state(8, day: 18), todayKey: Sample.key(18))
        XCTAssertEqual(cells[2].blocks.count, DiaryWeek.most)
        XCTAssertEqual(cells[2].more, 3)
        XCTAssertEqual(WordsDiary.more(cells[2].more), "+3")
    }

    func test最新的一趟是最上面那天的最後一趟() {
        var both = state(2, day: 18)
        both.days[Sample.key(17)] = DayRecord(beans: [November.bean(17, 9, 0, len: 25)])
        let latest = DiaryWeek.latest(DiaryRope.days(both))
        XCTAssertEqual(latest?.dayKey, Sample.key(18))
        XCTAssertEqual(latest?.index, 1)
        XCTAssertEqual(latest?.bean, both.days[Sample.key(18)]?.beans.last)
        XCTAssertNil(DiaryWeek.latest([]))
    }
}
