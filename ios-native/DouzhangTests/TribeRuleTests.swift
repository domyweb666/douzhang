@testable import Douzhang
import XCTest

/// 遊戲層的假資料：十一月的番茄。2026-11-02、09、16、23 是週一。
enum TribeSample {
    static let now = Moment.local(2026, 11, 18, 12)
    /// 一天排幾分鐘：不碰每日上限，幾分鐘就是幾份
    private static let dayLen = 300

    /// 一個標籤累計的神力（還沒取整數）。
    struct PowerLine {
        var power: Double
    }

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

    /// 每個標籤累計剛好這麼多份：從 11 月 1 日排起，一天只放一個標籤。
    /// 前三天一天一顆，都挑查表是 C 的；再多會碰到保底（連三包 C 下一包升 B），
    /// 所以之後的日子拆成不到十分鐘的幾顆：沒有包，也就不會多帶。
    static func have(_ amounts: [String: Int]) -> AppState {
        var state = Store.blank()
        var day = 1
        for typeId in amounts.keys.sorted() {
            var left = amounts[typeId] ?? 0
            while left > 0 {
                let len = min(left, dayLen)
                let whole = November.bean(day, 8, 0, len: Double(len), typeId: typeId)
                let beans = day > SackRule.pityRun ? crumbs(whole) : [SackSample.quiet(whole)]
                state.days[Sample.key(day)] = DayRecord(beans: beans, voids: [])
                left -= len
                day += 1
            }
        }
        return state
    }

    /// 拆成一顆九分鐘的幾顆，加起來一樣長。
    private static func crumbs(_ bean: Bean) -> [Bean] {
        let most = SackRule.minMinutes - 1
        return stride(from: 0, to: bean.len, by: most).map { past in
            var part = bean
            part.len = min(most, bean.len - past)
            part.keptAt = bean.keptAt - (bean.len - past - part.len) * Moment.minute
            part.start = part.keptAt - part.len * Moment.minute
            return part
        }
    }

    /// tree 是樹上點過的：第 2 棟起要先學會才動得了工，要蓋的測試自己帶。
    static func shot(
        _ state: AppState,
        plots: [Int: TribePlot] = [:],
        tree: TreeLog = TreeLog()
    ) -> TribeSnapshot {
        Tribe.snapshot(state, plots: plots, tree: tree, now: now)
    }

    /// 現在設定裡有的標籤才有；刪掉的回 nil。
    static func line(_ state: AppState, _ typeId: String) -> PowerLine? {
        guard state.settings.types.contains(where: { $0.id == typeId }) else { return nil }
        return PowerLine(power: Tribe.powerByType(state)[typeId] ?? 0)
    }

    /// 地上的一樣東西；paid 不給就是付滿的。
    static func plot(_ typeId: String, tier: Int, paid: Int? = nil) -> TribePlot {
        let cost = TribeRule.cost(tier: tier) ?? 0
        let amount = paid ?? cost
        return TribePlot(
            typeId: typeId,
            tier: tier,
            paid: amount,
            startedAt: now,
            doneAt: amount >= cost ? now : nil
        )
    }

    /// 選單上的一列。動工只認標籤與第幾棟，其他欄位照現在的清單重查，所以隨便填。
    static func offer(_ typeId: String, tier: Int) -> TribeOffer {
        let god = TribeRule.god(typeId)
        return TribeOffer(
            typeId: typeId,
            god: god,
            goods: TribeRule.goods(god),
            tagName: "",
            color: .red,
            tier: tier,
            cost: TribeRule.cost(tier: tier) ?? 0,
            balance: 0,
            canStart: true
        )
    }

    /// 那塊地上的東西；空地、還沒開的回 nil。
    static func built(_ state: TribePlotState) -> TribeBuilt? {
        if case let .site(built) = state {
            return built
        }
        if case let .done(built) = state {
            return built
        }
        return nil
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

/// 時代看總專注時數；預設標籤照編號對神職，自訂標籤是無名之神。
final class TribeEraTests: XCTestCase {
    func test時代門檻零二十八十小時() {
        // 鐵器（200）、城邦（500）在下一條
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
        XCTAssertEqual(bronze.hoursToNextEra ?? 0, 120, accuracy: 0.0001)
    }

    func test二百小時到鐵器五百小時到城邦() {
        // 時代不套每日上限：每天 1200 分，10 天剛好 200 小時、25 天剛好 500 小時
        var almost = TribeSample.daily(9, len: 1200)
        almost.days[Sample.key(10)] = November.day(November.bean(10, 8, 0, len: 1199))
        XCTAssertEqual(TribeSample.shot(almost).era, .bronze)
        let iron = TribeSample.shot(TribeSample.daily(10, len: 1200))
        XCTAssertEqual(iron.era, .iron)
        XCTAssertEqual(iron.totalHours, 200, accuracy: 0.0001)
        XCTAssertEqual(iron.openRows, 5)
        XCTAssertEqual(iron.hoursToNextEra ?? 0, 300, accuracy: 0.0001)
        // 499.9 小時還是鐵器
        var late = TribeSample.daily(24, len: 1200)
        late.days[Sample.key(25)] = November.day(November.bean(25, 8, 0, len: 1194))
        XCTAssertEqual(TribeSample.shot(late).era, .iron)
        let city = TribeSample.shot(TribeSample.daily(25, len: 1200))
        XCTAssertEqual(city.era, .city)
        XCTAssertEqual(city.openRows, 6)
        XCTAssertNil(city.hoursToNextEra)
        XCTAssertNil(Tribe.hoursToNext(.city, minutes: 0))
        XCTAssertNil(TribeEra.city.next)
    }

    func test時代的數字每一欄都跟時代一樣多() {
        let eras = TribeEra.allCases
        XCTAssertEqual(eras.map(\.rawValue), [0, 1, 2, 3, 4])
        XCTAssertEqual(TribeRule.eraHours, [0, 20, 80, 200, 500])
        XCTAssertEqual(TribeRule.rowsAtEra.count, eras.count)
        XCTAssertEqual(eras.map { TribeRule.openRows($0) }, [2, 3, 4, 5, 6])
        XCTAssertEqual(TribeRule.plotCount, 36)
        XCTAssertEqual(TribeRule.tiers, 5)
        XCTAssertEqual((4 ... 6).map { TribeRule.cost(tier: $0) }, [900, 1200, nil])
    }

    func test沒有番茄是石器而且不會壞() {
        let shot = TribeSample.shot(Store.blank())
        XCTAssertEqual(shot.era, .stone)
        XCTAssertEqual(shot.totalHours, 0)
        XCTAssertEqual(shot.stocks.map(\.id), ["t1", "t2", "t3", "t4", "t5"])
        XCTAssertTrue(shot.history.isEmpty)
        XCTAssertNil(shot.oracle)
    }

    func test時代不套每日上限() {
        let state = TribeSample.oneDay([November.bean(3, 0, 0, len: 1200)])
        XCTAssertEqual(TribeSample.shot(state).era, .farming)
        XCTAssertEqual(TribeSample.line(state, "t1")?.power, 480)
    }

    func test預設標籤照編號對神職自訂標籤是無名之神() {
        var state = TribeSample.oneDay([November.bean(3, 9, 0, len: 30, typeId: "c1")])
        state.settings.types[1].name = "上班"
        state.settings.types.append(TagType(id: "c1", name: "畫畫", len: 30, color: .blue))
        let stocks = TribeSample.shot(state).stocks
        XCTAssertEqual(stocks.map(\.god), [.earth, .forge, .wisdom, .stars, .strength, .nameless])
        XCTAssertEqual(stocks[1].tagName, "上班")
        XCTAssertEqual(stocks.last?.tagName, "畫畫")
        XCTAssertEqual(stocks.last?.color, .blue)
        XCTAssertEqual(stocks.last?.earned, 30)
    }
}

/// 畫面上排幾排地：照時代，但有東西的地塊一定排得到。
final class TribeRowsTests: XCTestCase {
    private func rows(_ state: AppState, _ plots: [Int: TribePlot] = [:]) -> Int {
        let shot = TribeSample.shot(state, plots: plots)
        return TribeLand.shownRows(era: shot.era, plots: shot.plots)
    }

    func test五個時代畫面上排四四五六六排() {
        XCTAssertEqual(TribeRule.shownRowsMin, 4)
        XCTAssertEqual(TribeEra.allCases.map { TribeRule.shownRows($0) }, [4, 4, 5, 6, 6])
    }

    func test只有空地與沒開的地照時代() {
        XCTAssertEqual(rows(Store.blank()), 4)
        XCTAssertEqual(rows(Store.blank(), [0: TribeSample.plot("t1", tier: 0)]), 4)
        XCTAssertEqual(rows(Store.blank(), [23: TribeSample.plot("t1", tier: 0)]), 4)
        XCTAssertEqual(rows(TribeSample.daily(16, len: 300)), 5)
        XCTAssertEqual(rows(TribeSample.daily(10, len: 1200)), 6)
        XCTAssertEqual(TribeLand.shownRows(era: .stone, plots: []), 4)
        XCTAssertEqual(TribeLand.shownRows(era: .city, plots: []), 6)
    }

    func test時代還沒到但後面的排有東西就排得到() {
        // 別台同步來的擺法先到、番茄後到
        XCTAssertEqual(rows(Store.blank(), [24: TribeSample.plot("t1", tier: 0)]), 5)
        XCTAssertEqual(rows(Store.blank(), [29: TribeSample.plot("t1", tier: 1)]), 5)
        XCTAssertEqual(rows(Store.blank(), [30: TribeSample.plot("t1", tier: 1, paid: 10)]), 6)
        let both = [2: TribeSample.plot("t1", tier: 0), 35: TribeSample.plot("t2", tier: 0)]
        XCTAssertEqual(rows(Store.blank(), both), 6)
        // 青銅本來就排五排：第五排有東西不會多一排
        let bronze = TribeSample.daily(16, len: 300)
        XCTAssertEqual(rows(bronze, [24: TribeSample.plot("t1", tier: 0)]), 5)
    }
}
