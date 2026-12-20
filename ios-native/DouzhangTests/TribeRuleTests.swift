@testable import Douzhang
import XCTest

/// 遊戲層的假資料：十一月的番茄。2026-11-02、09、16、23 是週一。
enum TribeSample {
    static let now = Moment.local(2026, 11, 18, 12)

    /// 一天裡的幾顆，放在 11 月的某一天。
    static func oneDay(_ beans: [Bean], day: Int = 3) -> AppState {
        var state = Store.blank()
        state.days[Sample.key(day)] = DayRecord(beans: beans, voids: [])
        return state
    }

    /// 從 11 月 1 日起連續幾天，每天早上八點一顆這麼長的。
    static func daily(_ days: Int, len: Double, typeId: String = "t1") -> AppState {
        var state = Store.blank()
        for day in 1 ... days {
            state.days[Sample.key(day)] = November.day(
                November.bean(day, 8, 0, len: len, typeId: typeId)
            )
        }
        return state
    }

    static func shot(_ state: AppState, built: [String: Int] = [:]) -> TribeSnapshot {
        Tribe.snapshot(state, built: built, now: now)
    }

    static func line(_ state: AppState, _ typeId: String, built: Int = 0) -> TribeLine? {
        shot(state, built: [typeId: built]).lines.first { $0.id == typeId }
    }
}

/// 神力：每分鐘 1 點、記在那顆的標籤上、一天有上限。
final class TribePowerTests: XCTestCase {
    private func power(_ beans: [Bean], _ typeId: String = "t1") -> Double? {
        TribeSample.line(TribeSample.oneDay(beans), typeId)?.power
    }

    func test一天前三百六十分鐘全額() {
        XCTAssertEqual(power([November.bean(3, 6, 0, len: 359)]), 359)
        XCTAssertEqual(power([November.bean(3, 6, 0, len: 360)]), 360)
    }

    func test過了三百六十分鐘減半() {
        XCTAssertEqual(power([November.bean(3, 6, 0, len: 361)]), 360.5)
        XCTAssertEqual(power([November.bean(3, 6, 0, len: 600)]), 480)
    }

    func test過了六百分鐘不給() {
        XCTAssertEqual(power([November.bean(3, 6, 0, len: 601)]), 480)
        let more = [November.bean(3, 0, 0, len: 600), November.bean(3, 11, 0, len: 50)]
        XCTAssertEqual(power(more), 480)
    }

    func test一顆跨過界線切開算而且照收下時刻排() {
        // 故意把晚收的排前面：算的時候要照收下時刻
        let late = November.bean(3, 15, 0, len: 20, typeId: "t2")
        let early = November.bean(3, 6, 0, len: 350)
        let state = TribeSample.oneDay([late, early])
        XCTAssertEqual(TribeSample.line(state, "t1")?.power, 350)
        // 350 到 360 全額 10，360 到 370 減半 5
        XCTAssertEqual(TribeSample.line(state, "t2")?.power, 15)
    }

    func test上限是一天一天算的() {
        let state = TribeSample.daily(2, len: 360)
        XCTAssertEqual(TribeSample.line(state, "t1")?.power, 720)
    }

    func test延長的分鐘也算而且跟分析頁的總分鐘一樣() {
        let state = TribeSample.oneDay([
            November.bean(3, 9, 0, len: 25, flow: 15),
            November.bean(3, 10, 0, len: 50, typeId: "t2"),
        ])
        let shot = TribeSample.shot(state)
        XCTAssertEqual(TribeSample.line(state, "t1")?.power, 40)
        let stats = Stats.stats(state, keys: Array(state.days.keys))
        XCTAssertEqual(shot.totalHours * TribeRule.minutesPerHour, stats.minutes, accuracy: 0.001)
    }

    func test作廢的不給也不扣() {
        var state = TribeSample.oneDay([November.bean(3, 9, 0, len: 25)])
        let before = TribeSample.shot(state)
        var entry = Sample.voided(3, 14, minute: 18)
        entry.notes = ["買牛奶"]
        entry.pings = ["同事"]
        state.days[Sample.key(3)]?.voids = [entry]
        state.days[Sample.key(4)] = DayRecord(beans: [], voids: [Sample.voided(4, 9, minute: 20)])
        XCTAssertEqual(TribeSample.shot(state), before)
    }

    func test切開算的小函式() {
        XCTAssertEqual(Tribe.dayPower(used: 0, add: 30), 30)
        XCTAssertEqual(Tribe.dayPower(used: 590, add: 20), 5)
        XCTAssertEqual(Tribe.dayPower(used: 300, add: 400), 180)
        XCTAssertEqual(Tribe.dayPower(used: 700, add: 25), 0)
    }
}

/// 時代看總專注時數；每條線的下一棟四種狀態；自訂標籤是無名之神。
final class TribeLineTests: XCTestCase {
    func test時代門檻零二十八十小時() {
        // 每天 300 分：4 天剛好 20 小時、16 天剛好 80 小時
        var almost = TribeSample.daily(3, len: 300)
        almost.days[Sample.key(4)] = November.day(November.bean(4, 8, 0, len: 299))
        let stone = TribeSample.shot(almost)
        XCTAssertEqual(stone.era, .stone)
        XCTAssertEqual(stone.hoursToNextEra ?? 0, 1.0 / 60, accuracy: 0.0001)
        let farming = TribeSample.shot(TribeSample.daily(4, len: 300))
        XCTAssertEqual(farming.era, .farming)
        XCTAssertEqual(farming.totalHours, 20, accuracy: 0.0001)
        XCTAssertEqual(farming.hoursToNextEra ?? 0, 60, accuracy: 0.0001)
        let bronze = TribeSample.shot(TribeSample.daily(16, len: 300))
        XCTAssertEqual(bronze.era, .bronze)
        XCTAssertNil(bronze.hoursToNextEra)
    }

    func test沒有番茄是石器而且不會壞() {
        let shot = TribeSample.shot(Store.blank())
        XCTAssertEqual(shot.era, .stone)
        XCTAssertEqual(shot.totalHours, 0)
        XCTAssertEqual(shot.lines.map(\.id), ["t1", "t2", "t3", "t4", "t5"])
        XCTAssertTrue(shot.history.isEmpty)
        XCTAssertNil(shot.oracle)
    }

    func test時代不套每日上限() {
        let state = TribeSample.oneDay([November.bean(3, 0, 0, len: 1200)])
        XCTAssertEqual(TribeSample.shot(state).era, .farming)
        XCTAssertEqual(TribeSample.line(state, "t1")?.power, 480)
    }

    func test差神力() {
        let state = TribeSample.daily(1, len: 100)
        XCTAssertEqual(TribeSample.line(state, "t1")?.next, .needPower(200))
        XCTAssertEqual(TribeSample.line(state, "t2")?.next, .needPower(300))
    }

    func test可以蓋() {
        XCTAssertEqual(TribeSample.line(TribeSample.daily(1, len: 300), "t1")?.next, .canBuild)
        // 第二棟：神力到 1200 時總時數一定也到 20 小時了
        let second = TribeSample.line(TribeSample.daily(4, len: 300), "t1", built: 1)
        XCTAssertEqual(second?.next, .canBuild)
        XCTAssertEqual(second?.built, 1)
    }

    func test等時代() {
        // 12 天 × 300 分＝3600 神力、60 小時：第三棟神力夠了，青銅要 80 小時
        let state = TribeSample.daily(12, len: 300)
        XCTAssertEqual(TribeSample.line(state, "t1", built: 2)?.next, .needEra(.bronze))
        XCTAssertEqual(TribeSample.line(state, "t1", built: 1)?.next, .canBuild)
    }

    func test蓋完() {
        let line = TribeSample.line(Store.blank(), "t1", built: 3)
        XCTAssertEqual(line?.next, .done)
        // 檔裡的數字超過三棟也只算三棟
        XCTAssertEqual(TribeSample.line(Store.blank(), "t1", built: 9)?.built, 3)
    }

    func test預設標籤照編號對神職自訂標籤是無名之神() {
        var state = TribeSample.oneDay([November.bean(3, 9, 0, len: 30, typeId: "c1")])
        state.settings.types[1].name = "上班"
        state.settings.types.append(TagType(id: "c1", name: "畫畫", len: 30, color: .blue))
        let lines = TribeSample.shot(state).lines
        XCTAssertEqual(lines.map(\.god), [.earth, .forge, .wisdom, .stars, .strength, .nameless])
        XCTAssertEqual(lines[1].tagName, "上班")
        XCTAssertEqual(lines.last?.tagName, "畫畫")
        XCTAssertEqual(lines.last?.color, .blue)
        XCTAssertEqual(lines.last?.power, 30)
    }

    func test刪掉的標籤不列出來神力也不併進別條線() {
        var state = TribeSample.oneDay([November.bean(3, 9, 0, len: 30, typeId: "t5")])
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        let shot = TribeSample.shot(state)
        XCTAssertEqual(shot.lines.map(\.id), ["t1", "t2", "t3", "t4"])
        XCTAssertEqual(shot.lines.map(\.power), [0, 0, 0, 0])
        XCTAssertEqual(shot.totalHours, 0.5, accuracy: 0.0001)
    }
}
