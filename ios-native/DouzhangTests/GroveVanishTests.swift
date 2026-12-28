@testable import Douzhang
import XCTest

/// 同一樣重複時留哪一塊：蓋好的先於工地，再來時刻晚的，同一刻編號小的（跟 logic.js 的 tidy 同一個規則）。
/// 最要緊的是只蓋和搬、讀到誰的舊檔都一樣，那一樣不會整個不見。
final class GroveVanishTests: XCTestCase {
    private let now = GroveSample.now

    private func sheet(_ item: String, at index: Int, _ time: Millis) -> TribeSheet {
        TribeSheet(plots: [index: GroveSample.plot(item, at: time)], marks: [index: time])
    }

    private func site(_ typeId: String, at index: Int, _ time: Millis) -> TribeSheet {
        let plot = TribePlot(typeId: typeId, tier: 1, paid: 10, startedAt: time, doneAt: nil)
        return TribeSheet(plots: [index: plot], marks: [index: time])
    }

    private func moved(
        _ sheet: TribeSheet,
        _ from: Int,
        _ into: Int,
        _ time: Millis
    ) -> TribeSheet {
        var next = sheet
        next.plots[into] = next.plots.removeValue(forKey: from)
        next.marks[from] = TribeJoin.stamp(time, after: next.marks[from])
        next.marks[into] = TribeJoin.stamp(time, after: next.marks[into])
        return next
    }

    private func merged(_ one: TribeSheet, _ two: TribeSheet) -> TribeSheet {
        TribeJoin.merged(one, [two])
    }

    // MARK: 審查找到的那兩種

    /// 甲蓋在 0、乙蓋在 5；乙合到甲的舊檔，甲同時搬到 7 又合到乙的舊檔。
    func test兩台各蓋同一樣一台搬走各讀到舊檔還在() {
        let one = sheet("earth:1", at: 0, now)
        let two = sheet("earth:1", at: 5, now + 10)
        let pad = merged(two, one)
        let phone = merged(moved(one, 0, 7, now + 20), two)
        for both in [merged(phone, pad), merged(pad, phone)] {
            XCTAssertEqual(both.plots.keys.sorted(), [7])
            XCTAssertEqual(both.marks, [0: now + 20, 5: now + 10, 7: now + 20])
        }
    }

    /// 工地的編號比較小、時刻也比較晚：還是留蓋好的。新舊寫法、自訂標籤都一樣。
    func test工地壓不掉蓋好的() {
        let old = TribeSheet(plots: [8: TribeSample.plot("t1", tier: 1)], marks: [8: now])
        for built in [sheet("earth:1", at: 8, now), old] {
            let both = merged(site("t1", at: 3, now + 50), built)
            XCTAssertEqual(both.plots, built.plots)
            XCTAssertEqual(both.marks, [3: now + 50, 8: now])
            XCTAssertEqual(both, merged(built, site("t1", at: 3, now + 50)))
        }
        let custom = TribeSheet(plots: [8: TribeSample.plot("c1", tier: 1)], marks: [8: now])
        XCTAssertEqual(merged(site("c1", at: 3, now + 50), custom).plots, custom.plots)
    }

    /// 兩個工地：留最後動過的那一個；同一條線不同棟的工地也只留一個。
    func test兩個工地留最後動過的() {
        let first = site("t1", at: 3, now)
        XCTAssertEqual(merged(first, site("t1", at: 9, now + 1)).plots.keys.sorted(), [9])
        XCTAssertEqual(merged(first, site("t1", at: 9, now)).plots.keys.sorted(), [3])
        var second = site("t1", at: 9, now + 1)
        second.plots[9]?.tier = 2
        XCTAssertEqual(merged(first, second).plots.keys.sorted(), [9])
    }

    /// 手機檔與雲端檔讀進來就有重複的（手改過、以前的版本存的）：也看時刻，不看蓋好那一刻。
    func test讀檔時重複的看時刻() throws {
        let text = """
        {"v":3,"plots":{"2":{"typeId":"t1","tier":1,"paid":100,"startedAt":9000,"doneAt":9000},
        "6":{"typeId":"t1","tier":1,"paid":100,"startedAt":1000,"doneAt":1000}},
        "marks":{"2":9000,"6":9500}}
        """
        for sheet in GroveSample.both(text) {
            XCTAssertEqual(sheet?.plots.keys.sorted(), [6])
            XCTAssertEqual(sheet?.marks, [2: 9000, 6: 9500])
        }
    }

    // MARK: 隨機

    private struct Dice {
        var seed: UInt64

        mutating func roll(_ count: Int) -> Int {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((seed >> 33) % UInt64(count))
        }
    }

    /// 三台一起走：蓋、搬、傳、拉（可能拉到上上次的舊檔）。每次都挑沒人用過的地，
    /// 所以不含「兩台搬到同一塊地」，那種輸的那一棟照規則會不見。
    private struct Walk {
        var phones = [TribeSheet(), TribeSheet(), TribeSheet()]
        var files: [[TribeSheet]] = [[TribeSheet()], [TribeSheet()], [TribeSheet()]]
        var cells = Array(0 ..< TribeRule.plotCount)
        var built: Set<GroveItem> = []
        var time: Millis

        mutating func step(_ dice: inout Dice) {
            let mine = dice.roll(3)
            time += Double(dice.roll(2))
            switch dice.roll(4) {
            case 0:
                build(["earth:1", "forge:1"][dice.roll(2)], on: mine, &dice)
            case 1:
                move(on: mine, &dice)
            case 2:
                files[mine].append(phones[mine])
            default:
                let other = files[(mine + 1 + dice.roll(2)) % 3]
                let file = other[max(0, other.count - 1 - dice.roll(2))]
                phones[mine] = TribeJoin.merged(phones[mine], [file])
            }
        }

        private mutating func build(_ text: String, on phone: Int, _ dice: inout Dice) {
            guard let item = GroveItem(text), !items(on: phone).contains(item) else { return }
            let cell = cells.remove(at: dice.roll(cells.count))
            phones[phone].plots[cell] = GroveSample.plot(text, at: time)
            phones[phone].marks[cell] = time
            built.insert(item)
        }

        private mutating func move(on phone: Int, _ dice: inout Dice) {
            let taken = phones[phone].plots.keys.sorted()
            guard !taken.isEmpty else { return }
            let from = taken[dice.roll(taken.count)]
            let cell = cells.remove(at: dice.roll(cells.count))
            phones[phone].plots[cell] = phones[phone].plots.removeValue(forKey: from)
            // 跟小本子的 keep 一樣：兩塊蓋同一個時刻，比搬走前的晚
            let mark = TribeJoin.stamp(time, after: phones[phone].marks[from])
            phones[phone].marks[from] = mark
            phones[phone].marks[cell] = mark
        }

        func items(on phone: Int) -> [GroveItem] {
            phones[phone].plots.values.compactMap { GroveItem(plot: $0) }
        }

        /// 最後都連上線：輪流拉兩輪。
        mutating func meet() {
            for turn in 0 ..< 6 {
                let others = (0 ..< 3).filter { $0 != turn % 3 }.map { phones[$0] }
                phones[turn % 3] = TribeJoin.merged(phones[turn % 3], others)
            }
        }
    }

    func test只蓋和搬讀到舊檔也一樣都不會少最後每台一樣() {
        var dice = Dice(seed: 31)
        for round in 0 ..< 3000 {
            var walk = Walk(time: now)
            for _ in 0 ..< 16 {
                walk.step(&dice)
            }
            walk.meet()
            XCTAssertEqual(walk.phones[0], walk.phones[1], "第 \(round) 輪")
            XCTAssertEqual(walk.phones[1], walk.phones[2], "第 \(round) 輪")
            // 蓋過的都在，而且各只有一棟
            let left = walk.items(on: 0)
            XCTAssertEqual(left.count, walk.built.count, "第 \(round) 輪")
            XCTAssertEqual(Set(left), walk.built, "第 \(round) 輪")
        }
    }
}
