@testable import Douzhang
import XCTest

/// 最後收下的那顆換到什麼：進倉庫幾份（照每日上限）、是不是第一顆、有沒有到新時代。
final class TribeGainTests: XCTestCase {
    private func gain(_ beans: [Bean]) -> TribeGain? {
        Tribe.lastGain(TribeSample.oneDay(beans))
    }

    func test沒有番茄沒有只有一顆是第一顆() throws {
        XCTAssertNil(Tribe.lastGain(Store.blank()))
        let only = try XCTUnwrap(gain([November.bean(3, 9, 0, len: 25, typeId: "t2")]))
        XCTAssertTrue(only.isFirst)
        let two = [November.bean(3, 9, 0, len: 25), November.bean(3, 10, 0, len: 25)]
        XCTAssertEqual(gain(two)?.isFirst, false)
    }

    func test幾分鐘就是幾份延長的也算() throws {
        let bean = November.bean(3, 9, 0, len: 25, typeId: "t2")
        let plain = try XCTUnwrap(gain([bean]))
        XCTAssertEqual(plain.amount, 25)
        XCTAssertEqual(plain.minutes, 25)
        XCTAssertEqual(plain.typeId, "t2")
        XCTAssertEqual(plain.goods, .stone)
        XCTAssertEqual(plain.tagName, "工作")
        XCTAssertEqual(plain.time, bean.keptAt)
        // 很舊的資料沒有編號：用收下時刻補，跟部落史那一條同一個
        XCTAssertEqual(plain.key, Store.recordId(bean.keptAt))
        let history = TribeSample.shot(TribeSample.oneDay([bean])).history
        XCTAssertEqual(history.first?.id, "bean-" + plain.key)
        var named = November.bean(3, 9, 0, len: 25, typeId: "t2", flow: 5)
        named.id = "r42"
        let longer = try XCTUnwrap(gain([named]))
        XCTAssertEqual(longer.amount, 30)
        XCTAssertEqual(longer.minutes, 30)
        XCTAssertEqual(longer.key, "r42")
    }

    func test挑的是最後收下的那顆() {
        // 故意把晚收的排前面
        let late = November.bean(3, 15, 0, len: 20, typeId: "t2")
        let early = November.bean(3, 6, 0, len: 40)
        XCTAssertEqual(gain([late, early])?.typeId, "t2")
        XCTAssertEqual(gain([late, early])?.amount, 20)
        var state = TribeSample.oneDay([late, early])
        state.days[Sample.key(2)] = November.day(November.bean(2, 9, 0, len: 300, typeId: "t3"))
        XCTAssertEqual(Tribe.lastGain(state)?.amount, 20)
        XCTAssertEqual(TribeSample.shot(state).lastGain, Tribe.lastGain(state))
    }

    func test今天領完之後的那顆是零() {
        let beans = [
            November.bean(3, 0, 0, len: 600),
            November.bean(3, 12, 0, len: 25, typeId: "t2"),
        ]
        XCTAssertEqual(gain(beans)?.amount, 0)
        XCTAssertEqual(gain(beans)?.minutes, 25)
    }

    func test跨過全額界線的那顆切開算() {
        // 350 到 360 全額 10，360 到 370 減半 5
        let beans = [
            November.bean(3, 6, 0, len: 350),
            November.bean(3, 15, 0, len: 20, typeId: "t2"),
        ]
        XCTAssertEqual(gain(beans)?.amount, 15)
    }

    func test半份半份累計起來才進位() {
        // 滿 360 之後每分鐘半份：第一顆 1 分鐘還湊不滿 1 份，第二顆才進 1 份
        let full = November.bean(3, 0, 0, len: 360)
        let first = November.bean(3, 12, 0, len: 1, typeId: "t2")
        let second = November.bean(3, 13, 0, len: 1, typeId: "t2")
        XCTAssertEqual(gain([full, first])?.amount, 0)
        XCTAssertEqual(gain([full, first, second])?.amount, 1)
        XCTAssertEqual(Tribe.earned(TribeSample.oneDay([full, first, second]))["t2"], 1)
    }

    func test這顆讓部落到了新時代才帶時代() {
        XCTAssertNil(Tribe.lastGain(TribeSample.daily(3, len: 300))?.era)
        XCTAssertEqual(Tribe.lastGain(TribeSample.daily(4, len: 300))?.era, .farming)
        // 到了之後再收的不帶
        XCTAssertNil(Tribe.lastGain(TribeSample.daily(5, len: 300))?.era)
        // 一次跨兩個帶後面那個
        XCTAssertEqual(gain([November.bean(3, 0, 0, len: 4800)])?.era, .bronze)
    }

    func test跨過二百小時那顆帶鐵器跨過五百帶城邦() {
        // 每天 1200 分：第 10 天剛好 200 小時、第 25 天剛好 500 小時
        XCTAssertNil(Tribe.lastGain(TribeSample.daily(9, len: 1200))?.era)
        XCTAssertEqual(Tribe.lastGain(TribeSample.daily(10, len: 1200))?.era, .iron)
        XCTAssertNil(Tribe.lastGain(TribeSample.daily(11, len: 1200))?.era)
        XCTAssertEqual(Tribe.lastGain(TribeSample.daily(25, len: 1200))?.era, .city)
        // 部落史四個時代都有一條，新的在前
        let history = TribeSample.shot(TribeSample.daily(25, len: 1200)).history
        let eras = history.compactMap { event -> TribeEra? in
            if case let .era(era, _) = event {
                return era
            }
            return nil
        }
        XCTAssertEqual(eras, [.city, .iron, .bronze, .farming])
    }

    func test最後那顆的標籤刪掉了就沒有() {
        var state = TribeSample.oneDay([
            November.bean(3, 9, 0, len: 25),
            November.bean(3, 10, 0, len: 30, typeId: "t5"),
        ])
        XCTAssertEqual(Tribe.lastGain(state)?.typeId, "t5")
        let gone = state.settings.types.removeLast()
        state.settings.removedTypes = [RemovedTag(type: gone, removedAt: TribeSample.now)]
        XCTAssertNil(Tribe.lastGain(state))
        XCTAssertNil(TribeSample.shot(state).lastGain)
    }
}
