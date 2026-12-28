@testable import Douzhang
import XCTest

/// 第 4 版的合併：兩台、三台、一新一舊（LL 規格 2.3，2.4 第 3、4 條）。
final class GroveJoinTests: XCTestCase {
    /// 比存檔裡每一塊地的時刻都晚
    private let now: Millis = 1_798_500_000_000

    private func old(_ text: String) throws -> TribeSheet {
        try XCTUnwrap(GroveSample.wire(text))
    }

    /// 在這塊地蓋一樣，時刻跟著蓋上。
    private func built(
        _ sheet: TribeSheet,
        _ item: String,
        at plot: Int,
        _ time: Millis
    ) -> TribeSheet {
        var next = sheet
        next.plots[plot] = GroveSample.plot(item, at: time)
        next.marks[plot] = time
        return next
    }

    private func merged(_ one: TribeSheet, _ two: TribeSheet) -> TribeSheet {
        TribeJoin.merged(one, [two])
    }

    // MARK: 兩台

    func test兩台各蓋不同樣都在() throws {
        let base = try old(GroveSaves.join)
        let phone = built(base, "earth:4", at: 30, now)
        let pad = built(base, "wisdom:4", at: 31, now + 1)
        let both = merged(phone, pad)
        XCTAssertEqual(both.plots.count, base.plots.count + 2)
        XCTAssertEqual(both.plots[30], phone.plots[30])
        XCTAssertEqual(both.plots[31], pad.plots[31])
        XCTAssertEqual(both, merged(pad, phone))
    }

    func test兩台各蓋同一樣留時刻晚的同一刻才看編號() throws {
        let base = try old(GroveSaves.join)
        let phone = built(base, "earth:4", at: 31, now)
        let pad = built(base, "earth:4", at: 30, now + 1)
        let late = built(base, "earth:4", at: 31, now + 2)
        XCTAssertNil(merged(late, pad).plots[30])
        XCTAssertEqual(merged(late, pad).plots[31], late.plots[31])
        let same = built(base, "earth:4", at: 30, now)
        XCTAssertEqual(merged(phone, same).plots[30], same.plots[30])
        XCTAssertNil(merged(phone, same).plots[31])
        let both = merged(phone, pad)
        XCTAssertEqual(both.plots.count, base.plots.count + 1)
        XCTAssertEqual(both.plots[30], pad.plots[30])
        XCTAssertNil(both.plots[31])
        // 時刻留著：別台才會跟著拿掉
        XCTAssertEqual(both.marks[31], now)
        XCTAssertEqual(both, merged(pad, phone))
        XCTAssertEqual(merged(both, phone), both)
        XCTAssertEqual(merged(both, pad), both)
    }

    func test同一塊地各蓋一樣後蓋的贏同一刻兩台挑同一個() throws {
        let base = try old(GroveSaves.join)
        let phone = built(base, "earth:4", at: 30, now)
        let late = merged(phone, built(base, "forge:4", at: 30, now + 1))
        XCTAssertEqual(late.plots[30]?.item, "forge:4")
        let pad = built(base, "forge:4", at: 30, now)
        XCTAssertEqual(merged(phone, pad), merged(pad, phone))
        // 只差付的明細也挑得出同一個
        var cheap = phone
        cheap.plots[30]?.parts = ["grain": 756, "stone": 504]
        XCTAssertEqual(merged(phone, cheap), merged(cheap, phone))
    }

    /// 舊的那台蓋了同一樣（舊寫法）：算同一棟，留晚蓋的。
    func test新舊寫法的同一樣只留一棟自訂標籤的舊房子不算() {
        let made = GroveSample.plot("earth:1", at: now)
        let stood = TribeSample.plot("t1", tier: 1)
        let custom = TribeSample.plot("c1", tier: 1)
        let nameless = GroveSample.plot("nameless:1", at: now)
        let first = GroveItem.clean([2: made, 5: stood, 6: custom, 7: nameless])
        XCTAssertEqual(first, [2: made, 6: custom, 7: nameless])
        let second = GroveItem.clean([2: stood, 5: made])
        XCTAssertEqual(second, [5: made])
        XCTAssertEqual(GroveItem.clean([2: stood, 5: made], marks: [2: now + 1]), [2: stood])
        // 小東西蓋幾個都行
        let small = GroveSample.plot("earth:0", at: now)
        XCTAssertEqual(GroveItem.clean([1: small, 2: small]).count, 2)
        XCTAssertTrue(GroveItem.clean([36: made, -1: made]).isEmpty)
    }

    // MARK: 一新一舊

    /// 還沒更新的那台又點了一顆、換了一次、蓋了一個小東西，寫的是第 3 版。
    func test沒更新的那台寫的第三版照合新的那台蓋的還在() throws {
        let base = try old(GroveSaves.join)
        var phone = built(base, "earth:4", at: 30, now)
        phone.carry["r1798500000000"] = [GroveSample.load(.wood, 9)]
        phone.pin = GrovePin(item: "forge:3", time: now)
        let raw = try XCTUnwrap(BackupTribe.parsed(GroveSaves.join))
        var object = raw
        var nodes = JSONRead.object(raw["nodes"]) ?? [:]
        nodes["tech:0:t1"] = ["parts": ["t1": 40], "time": now + 3] as JSONObject
        object["nodes"] = nodes
        object["swaps"] = [
            "1798500000004": ["from": "t1", "to": "t3", "gave": 20, "got": 10] as JSONObject,
        ]
        var plots = JSONRead.object(raw["plots"]) ?? [:]
        plots["33"] = [
            "typeId": "t3", "tier": 0, "paid": 50, "startedAt": now, "doneAt": now,
        ] as JSONObject
        object["plots"] = plots
        let tablet = try old(XCTUnwrap(TribeWire.json(object)))
        let both = merged(phone, tablet)
        XCTAssertEqual(both.plots.count, base.plots.count + 2)
        XCTAssertEqual(both.plots[30], phone.plots[30])
        XCTAssertNotNil(both.tree.nodes["tech:0:t1"])
        XCTAssertEqual(both.tree.swaps.count, base.tree.swaps.count + 1)
        XCTAssertEqual(both.carry, phone.carry)
        XCTAssertEqual(both.pin, phone.pin)
        XCTAssertEqual(both, merged(tablet, phone))
    }

    func test三台新新舊怎麼排怎麼括都一樣() throws {
        let base = try old(GroveSaves.mid)
        var one = built(base, "earth:4", at: 30, now)
        one.carry = ["r1": [GroveSample.load(.wood, 160)], "r2": [GroveSample.load(.clay, 5)]]
        one.pin = GrovePin(item: "earth:2", time: now)
        var two = built(base, "stars:4", at: 31, now + 1)
        two.carry = ["r1": [GroveSample.load(.wood, 16)], "r3": [GroveSample.load(.hide, 7)]]
        two.pin = GrovePin(item: "wisdom:2", time: now)
        var three = base
        three.plots[2] = nil
        three.marks[2] = now + 2
        let all = [one, two, three]
        let want = TribeJoin.merged(one, [two, three])
        XCTAssertEqual(want.plots.count, base.plots.count + 1)
        for order in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]] {
            let list = order.map { all[$0] }
            XCTAssertEqual(merged(merged(list[0], list[1]), list[2]), want)
            XCTAssertEqual(merged(list[0], merged(list[1], list[2])), want)
        }
        // 字小的那一筆：跟 logic.js 一樣，"…,160]" 比 "…,16]" 小；釘的同一刻留字大的
        XCTAssertEqual(want.carry["r1"], [GroveSample.load(.wood, 160)])
        XCTAssertEqual(want.carry.count, 3)
        XCTAssertEqual(want.pin?.item, "wisdom:2")
    }

    // MARK: 釘的

    func test釘的後改的贏沒意見的不蓋掉壞的不算() {
        let first = GrovePin(item: "earth:2", time: now)
        let off = GrovePin(item: "", time: now + 1)
        XCTAssertEqual(GroveCarry.joined(first, off), off)
        XCTAssertEqual(GroveCarry.joined(off, first), off)
        XCTAssertEqual(GroveCarry.joined(first, nil), first)
        XCTAssertEqual(GroveCarry.joined(nil, first), first)
        XCTAssertNil(GroveCarry.joined(nil as GrovePin?, nil))
        let bad = GrovePin(item: "moon:1", time: now + 9)
        XCTAssertEqual(GroveCarry.joined(first, bad), first)
        let same = GrovePin(item: "", time: now)
        XCTAssertEqual(GroveCarry.joined(same, first), first)
    }

    /// 不釘之後按「讓村民挑」：帶著時刻，別台舊的「不釘」蓋不回來；時鐘往回調過也一樣。
    func test讓村民挑帶著時刻舊的不釘蓋不回來() {
        let off = GrovePin(item: "", time: now)
        let auto = GroveCarry.pinned(GrovePin.auto, now: now - 9, after: off)
        XCTAssertEqual(auto, GrovePin(item: "auto", time: now + 1))
        XCTAssertEqual(GroveCarry.joined(auto, off), auto)
        XCTAssertEqual(GroveCarry.joined(off, auto), auto)
        XCTAssertEqual(GroveCarry.pinned("", now: now + 5.5, after: auto).time, now + 5)
        XCTAssertEqual(GroveCarry.pinned("earth:2", now: now, after: nil).time, now)
        let sheet = TribeSheet(pin: auto)
        XCTAssertFalse(sheet.isEmpty)
        XCTAssertEqual(TribeWire.text(sheet).flatMap { GroveSample.wire($0) }, sheet)
        let text = #"{"v":4,"pin":{"item":"auto","time":1000}}"#
        for read in GroveSample.both(text) {
            XCTAssertEqual(read?.pin, GrovePin(item: "auto", time: 1000))
        }
    }
}

/// 隨機的新舊地塊、carry、pin（2.4 第 3 條）。交換、冪等：隨便什麼資料都成立。
/// 結合：這裡只在同一樣沒有重複時查。有重複時清理會丟掉一塊、留下空的記號，先後不同會留在不同的地，
/// 這裡只查再互相合一次就一樣；重複時東西會不會整個不見在 GroveVanishTests。
final class GroveLawsTests: XCTestCase {
    private struct Dice {
        var seed: UInt64

        mutating func pick<Value>(_ list: [Value]) -> Value {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return list[Int((seed >> 33) % UInt64(list.count))]
        }
    }

    private let now = GroveSample.now

    /// isLoose 是 false：每塊地只會蓋自己那一樣，不會重複（跟 TribeJoinLawsTests 同一個前提）。
    /// true：不同的地會蓋到同一樣，也有同一樣的工地。
    private func sheet(_ dice: inout Dice, isLoose: Bool) -> TribeSheet {
        var sheet = TribeSheet()
        for (index, god) in TribeGod.allCases.enumerated() where dice.pick([true, true, false]) {
            sheet.marks[index] = now + dice.pick([0, 1, 2])
            let time = now + dice.pick([0, 1])
            let kind = dice.pick(isLoose ? [0, 1, 2, 3] : [0, 1, 2])
            let item = isLoose ? dice.pick(["earth:1", "forge:1"]) : "\(god.rawValue):1"
            if kind == 1 {
                sheet.plots[index] = GroveSample.plot(item, tag: dice.pick(["t1", "c1"]), at: time)
            } else if kind == 2 {
                sheet.plots[index] = TribeSample.plot("p\(index)", tier: dice.pick([0, 1]))
            } else if kind == 3 {
                sheet.plots[index] = TribeSample.plot(dice.pick(["t1", "t2"]), tier: 1, paid: 10)
            }
        }
        for id in ["r1", "r2", "r3"] where dice.pick([true, false]) {
            let first = GroveSample.load(dice.pick([.wood, .grain]), dice.pick([16, 160]))
            let second = GroveSample.load(.clay, 5)
            sheet.carry[id] = dice.pick([[first], [first, second]])
        }
        if dice.pick([true, false]) {
            sheet.pin = GrovePin(item: dice.pick(["", "earth:2"]), time: now + dice.pick([0, 1]))
        }
        return TribeJoin.settled(sheet)
    }

    private func merged(_ one: TribeSheet, _ two: TribeSheet) -> TribeSheet {
        TribeJoin.merged(one, [two])
    }

    func test交換與冪等() {
        var dice = Dice(seed: 21)
        for round in 0 ..< 400 {
            let one = sheet(&dice, isLoose: true)
            let two = sheet(&dice, isLoose: true)
            let both = merged(one, two)
            XCTAssertEqual(both, merged(two, one), "第 \(round) 輪")
            XCTAssertEqual(merged(one, one), one, "第 \(round) 輪")
            XCTAssertEqual(merged(both, one), both, "第 \(round) 輪")
            XCTAssertEqual(merged(both, two), both, "第 \(round) 輪")
        }
    }

    func test會重複的怎麼括再互相合一次都一樣() {
        var dice = Dice(seed: 23)
        for round in 0 ..< 400 {
            let one = sheet(&dice, isLoose: true)
            let two = sheet(&dice, isLoose: true)
            let three = sheet(&dice, isLoose: true)
            let left = merged(merged(one, two), three)
            let right = merged(one, merged(two, three))
            let both = merged(left, right)
            XCTAssertEqual(both, merged(right, left), "第 \(round) 輪")
            XCTAssertEqual(merged(both, left), both, "第 \(round) 輪")
            XCTAssertEqual(merged(both, right), both, "第 \(round) 輪")
            // 三十樣裡同一樣只剩一塊；每一趟先裝什麼與釘的不受重複影響
            let items = both.plots.values.compactMap { GroveItem(plot: $0) }
            XCTAssertEqual(Set(items).count, items.count, "第 \(round) 輪")
            XCTAssertEqual(left.carry, right.carry, "第 \(round) 輪")
            XCTAssertEqual(left.pin, right.pin, "第 \(round) 輪")
        }
    }

    func test沒有重複時怎麼括都一樣寫成字再讀也一樣() throws {
        var dice = Dice(seed: 22)
        for round in 0 ..< 400 {
            let one = sheet(&dice, isLoose: false)
            let two = sheet(&dice, isLoose: false)
            let three = sheet(&dice, isLoose: false)
            let left = merged(merged(one, two), three)
            XCTAssertEqual(left, merged(one, merged(two, three)), "第 \(round) 輪")
            let text = try XCTUnwrap(TribeWire.text(left))
            XCTAssertEqual(GroveSample.wire(text), left, "第 \(round) 輪")
        }
    }
}
