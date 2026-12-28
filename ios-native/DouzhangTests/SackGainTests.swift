@testable import Douzhang
import XCTest

/// 開包多帶的物資：哪一趟有包、保底照紀錄的順序、怎麼加進倉庫、合併之後怎麼變（規格 8.1）。
final class SackGainTests: XCTestCase {
    private let dawn = Moment.local(2026, 11, 1, 0)

    private func key(_ bean: Bean) -> String {
        Tribe.key(of: bean)
    }

    // MARK: 哪一趟有包

    func test沒有包的趟不打斷也不算進連C() {
        // 前三趟 C，中間夾一趟 9 分鐘的，下一趟 C 照樣升成 B
        var beans = SackSample.hourly("CCC", from: 6)
        beans.append(SackSample.plain(at: Moment.local(2026, 11, 3, 9), len: 9))
        beans += SackSample.hourly("C", from: 10)
        let hauls = Tribe.sacks(TribeSample.oneDay(beans))
        XCTAssertEqual(SackSample.done(beans, in: hauls), "CCC-B")
        XCTAssertEqual(hauls.byType, ["t1": 5])
        // 三趟一分鐘騙不到
        let short = (0 ..< 3).map { index in
            SackSample.plain(at: Moment.local(2026, 11, 3, 6 + index), len: 1)
        }
        let cheat = short + SackSample.hourly("C", from: 10)
        let none = Tribe.sacks(TribeSample.oneDay(cheat))
        XCTAssertEqual(SackSample.done(cheat, in: none), "---C")
        XCTAssertEqual(none.byType, [:])
    }

    func test保底不看日期隔三個月照接() {
        var state = TribeSample.oneDay(SackSample.hourly("CC"))
        let early = SackSample.bean("C", at: Moment.local(2026, 8, 1, 9))
        state.days["2026-08-01"] = DayRecord(beans: [early], voids: [])
        let last = SackSample.hourly("C", day: 9)
        state.days[Sample.key(9)] = DayRecord(beans: last, voids: [])
        XCTAssertEqual(SackSample.done(last, in: Tribe.sacks(state)), "B")
    }

    func test每日上限減半的照減半算領完的沒有包() {
        let beans = SackSample.hourly(String(repeating: "A", count: 14), len: 50)
        let state = TribeSample.oneDay(beans)
        let hauls = Tribe.sacks(state)
        XCTAssertEqual(SackSample.done(beans, in: hauls), "AAAAAAAAAAAA--")
        let extras = beans.compactMap { hauls.byBean[key($0)]?.extra }
        XCTAssertEqual(extras, [25, 25, 25, 25, 25, 25, 25, 15, 13, 13, 13, 13])
        XCTAssertEqual(Tribe.earned(state, sacks: false)["t1"], 480)
        XCTAssertEqual(Tribe.earned(state)["t1"], 480 + 7 * 25 + 15 + 4 * 13)
    }

    func test刪掉的標籤多帶的進自己那一份() {
        var state = TribeSample.oneDay(
            SackSample.hourly("S", from: 6, typeId: "t5") + SackSample.hourly("A", from: 8)
        )
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        XCTAssertEqual(Tribe.sacks(state).byType, ["t5": 25, "t1": 13])
        XCTAssertEqual(Tribe.earned(state), ["t5": 50, "t1": 38])
    }

    func test撞號的兩趟只有一包() {
        let first = SackSample.bean("S", at: Moment.local(2026, 11, 3, 6))
        var twin = first
        twin.keptAt += Moment.minute
        let hauls = Tribe.sacks(TribeSample.oneDay([first, twin]))
        XCTAssertEqual(hauls.byType, ["t1": 25])
        XCTAssertEqual(hauls.rares, [.berries])
    }

    // MARK: 加起來

    func test三樣相加不相乘() throws {
        let bean = SackSample.bean("S", at: Moment.local(2026, 11, 3, 9), len: 45)
        let state = TribeSample.oneDay([bean])
        let keys = [TreeSample.key("t1", .tech, 3), TreeSample.key("t1", .tech, 2)]
        let tree = TreeSample.log(keys, time: dawn)
        let gain = try XCTUnwrap(Tribe.lastGain(state, tree: tree))
        XCTAssertEqual(gain.bonus, 13)
        XCTAssertEqual(gain.sack, SackOpen(grade: .s, extra: 45, rare: .berries))
        XCTAssertEqual(gain.amount, 45 + 13 + 45)
        XCTAssertEqual(Tribe.earned(state, tree: tree), ["t1": gain.amount])
        XCTAssertEqual(Tribe.earned(state, tree: tree, sacks: false), ["t1": 45 + 13])
    }

    func test太短與領完的那趟沒有包() throws {
        let short = try XCTUnwrap(Tribe.lastGain(TribeSample.oneDay([
            SackSample.plain(at: Moment.local(2026, 11, 3, 9), len: 9),
        ])))
        XCTAssertNil(short.sack)
        XCTAssertEqual(short.amount, 9)
        let full = SackSample.plain(at: Moment.local(2026, 11, 3, 0), len: 600)
        let over = SackSample.bean("S", at: Moment.local(2026, 11, 3, 12))
        let none = try XCTUnwrap(Tribe.lastGain(TribeSample.oneDay([full, over])))
        XCTAssertNil(none.sack)
        XCTAssertEqual(none.amount, 0)
    }

    /// 鐵則：同樣的分鐘不會比沒有開包時少一份。整份倉庫、每一個標籤、每一趟都看。
    func test同樣的分鐘不會比沒有開包時少() {
        var random = SackTestRandom(seed: 28)
        for round in 0 ..< 200 {
            let state = randomState(&random)
            let keys = [TreeSample.key("t1", .tech, 3), TreeSample.key("t2", .tech, 2)]
            let tree = TreeSample.log(keys, time: Moment.local(2026, 11, 4, 0))
            let sure = Tribe.earned(state, tree: tree, sacks: false)
            let more = Tribe.earned(state, tree: tree)
            XCTAssertEqual(Set(more.keys), Set(sure.keys), "第 \(round) 輪")
            for (typeId, amount) in sure {
                XCTAssertGreaterThanOrEqual(more[typeId] ?? 0, amount, "第 \(round) 輪 \(typeId)")
            }
            let hauls = Tribe.sacks(state)
            XCTAssertTrue(hauls.byBean.values.allSatisfy { $0.extra >= 0 })
            let opened = hauls.byBean.values.reduce(0) { $0 + $1.extra }
            let gap = more.values.reduce(0, +) - sure.values.reduce(0, +)
            XCTAssertEqual(gap, opened, "第 \(round) 輪")
        }
    }

    private func randomState(_ random: inout SackTestRandom) -> AppState {
        let lengths: [Double] = [1, 9, 10, 24.5, 25, 50, 90]
        let tags = ["t1", "t2", "t5", "gone"]
        var state = Store.blank()
        for day in 1 ... 8 {
            var beans: [Bean] = []
            for hour in 0 ..< Int.random(in: 0 ... 20, using: &random) {
                let past = Double(Int.random(in: 0 ..< 60000, using: &random))
                let len = lengths.randomElement(using: &random) ?? 25
                let typeId = tags.randomElement(using: &random) ?? "t1"
                let time = Moment.local(2026, 11, day, hour) + past
                beans.append(SackSample.plain(at: time, len: len, typeId: typeId))
            }
            state.days[Sample.key(day)] = DayRecord(beans: beans, voids: [])
        }
        return state
    }

    // MARK: 紀錄變了

    func test存的先後與同步一輪都不影響() {
        var random = SackTestRandom(seed: 7)
        let state = randomState(&random)
        let hauls = Tribe.sacks(state)
        XCTAssertFalse(hauls.byBean.isEmpty)
        var mixed = state
        for dayKey in state.days.keys {
            mixed.days[dayKey]?.beans.shuffle(using: &random)
        }
        XCTAssertEqual(Tribe.sacks(mixed), hauls)
        let synced = SyncMerge.merged(mixed, SyncSample.remote(state))
        XCTAssertEqual(Tribe.sacks(synced), hauls)
    }

    func test兩台合起來查表不變稀有的是前幾樣() {
        // 一台整點、一台半點，各自離線
        let mine = SackSample.hourly("CSCCSC", from: 6)
        let theirs = "SCCCS".enumerated().map { index, letter in
            SackSample.bean(letter, at: Moment.local(2026, 11, 3, 6 + index, 30))
        }
        let state = SyncMerge.merged(
            TribeSample.oneDay(mine),
            SyncSample.remote(TribeSample.oneDay(theirs))
        )
        let hauls = Tribe.sacks(state)
        XCTAssertEqual(hauls.byBean.count, mine.count + theirs.count)
        for bean in mine + theirs {
            let raw = SackSample.raw(bean)
            let grade = hauls.byBean[key(bean)]?.grade
            // 保底只會把 C 變 B，別的一律照查表
            XCTAssertTrue(grade == raw || (raw == .c && grade == .b))
        }
        XCTAssertEqual(hauls.rares, [.berries, .dog, .blueStone, .flute])
    }

    func test第幾個S拿第幾樣拿完就只多帶() {
        var state = Store.blank()
        var beans: [Bean] = []
        for day in 1 ... 5 {
            let made = SackSample.hourly("SSSSS", day: day)
            state.days[Sample.key(day)] = DayRecord(beans: made, voids: [])
            beans += made
        }
        let hauls = Tribe.sacks(state)
        XCTAssertEqual(hauls.rares, SackRare.allCases)
        let got = beans.map { hauls.byBean[key($0)]?.rare }
        XCTAssertEqual(got.compactMap(\.self), SackRare.allCases)
        XCTAssertEqual(got.firstIndex(of: nil), SackRare.allCases.count)
        XCTAssertEqual(hauls.byType, ["t1": 25 * 25])
    }

    func test排好的原樣回一樣大的維持先後() {
        let sorted = [(1.0, "a"), (1.0, "b"), (2.0, "c")]
        XCTAssertEqual(sorted.stableSorted { $0.0 }.map(\.1), ["a", "b", "c"])
        let mixed = [(2.0, "c"), (1.0, "a"), (1.0, "b")]
        XCTAssertEqual(mixed.stableSorted { $0.0 }.map(\.1), ["a", "b", "c"])
        XCTAssertEqual([(Double, String)]().stableSorted { $0.0 }.count, 0)
    }

    func test一萬趟算得夠快() {
        var state = Store.blank()
        for day in 0 ..< 1000 {
            let start = dawn + Double(day) * 24 * 60 * Moment.minute
            let beans = (0 ..< 10).map { index in
                SackSample.plain(at: start + Double(index * 60) * Moment.minute, len: 25)
            }
            state.days[String(format: "d%04d", day)] = DayRecord(beans: beans, voids: [])
        }
        let clock = ContinuousClock()
        // 機器忙的時候會抖，取最快的一次
        let times = (0 ..< 5).map { _ in
            clock.measure { XCTAssertEqual(Tribe.sacks(state).byBean.count, 10000) }
        }
        XCTAssertLessThan(times.min() ?? .seconds(9), .milliseconds(200))
    }
}
