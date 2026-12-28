@testable import Douzhang
import XCTest

/// 新手帶路幾組測試共用的：11 月 1 日起的紀錄、現在是 11 月 18 日中午。
enum GuideSample {
    static let now = TribeSample.now

    /// marks 不給就是地上從來沒動過；給 nil 是小本子的原檔讀不懂。
    static func shot(
        _ state: AppState,
        plots: [Int: TribePlot] = [:],
        marks: [Int: Millis]? = [:],
        tree: TreeLog = TreeLog()
    ) -> TribeSnapshot {
        Tribe.snapshot(state, plots: plots, tree: tree, marks: marks, now: now)
    }

    static func small(_ shot: TribeSnapshot, _ typeId: String = "t1") -> TribeOffer? {
        shot.offer(GroveItem(god: TribeRule.god(typeId), tier: 0).text)
    }

    static func balance(_ shot: TribeSnapshot, _ typeId: String = "t1") -> Int? {
        shot.stock(typeId)?.balance
    }

    /// 第一樣付這麼多份蓋好的小東西；跟原價一樣就不記價錢，跟動工寫的一樣。
    static func first(_ paid: Int, at time: Millis = now) -> TribePlot {
        TribePlot(
            typeId: "t1",
            tier: 0,
            paid: paid,
            startedAt: time,
            doneAt: time,
            cost: paid == TribeRule.smallCost ? nil : paid
        )
    }
}

/// 新手帶路走到哪一步、第一樣收幾份（TribeGuide）。
final class TribeGuideTests: XCTestCase {
    private func planted(_ shot: TribeSnapshot) -> TribeOffer? {
        guard case let .plant(offer)? = shot.step else { return nil }
        return offer
    }

    private func built(_ shot: TribeSnapshot) -> TribeBuilt? {
        guard case let .next(built)? = shot.step else { return nil }
        return built
    }

    func test沒有紀錄是第一步() {
        let shot = GuideSample.shot(Store.blank())
        XCTAssertEqual(shot.step, .focus)
        XCTAssertEqual(GuideSample.small(shot)?.cost, 50)
    }

    func test第一樣有幾份收幾份最多五十() throws {
        for (minutes, cost) in [(1, 1), (25, 25), (49, 49), (50, 50), (60, 50)] {
            let shot = GuideSample.shot(TribeSample.have(["t1": minutes]))
            let offer = try XCTUnwrap(planted(shot), "\(minutes)")
            XCTAssertEqual(offer.typeId, "t1")
            XCTAssertEqual(offer.tier, 0)
            XCTAssertEqual(offer.cost, cost, "\(minutes)")
            XCTAssertTrue(offer.canStart, "\(minutes)")
            // 清單裡是同一列；別的標籤、大房子照平常的價錢
            XCTAssertEqual(GuideSample.small(shot), offer)
            XCTAssertEqual(GuideSample.small(shot, "t2")?.cost, 50)
            XCTAssertEqual(GuideSample.small(shot, "t2")?.canStart, false)
            XCTAssertEqual(shot.offer("earth:1")?.cost, 100)
        }
    }

    func test別的標籤與自訂標籤跟著換() {
        for typeId in ["t2", "t3", "t4", "t5", TreeSample.custom] {
            let shot = GuideSample.shot(TreeSample.state([typeId: 25]))
            XCTAssertEqual(planted(shot)?.typeId, typeId)
            XCTAssertEqual(planted(shot)?.cost, 25, typeId)
            XCTAssertEqual(planted(shot)?.god, TribeRule.god(typeId))
        }
    }

    func test收過幾趟才蓋的用最後那趟的標籤沒存貨就用有存貨的() {
        // 照標籤排日子：最後一趟是 t3
        let two = GuideSample.shot(TribeSample.have(["t1": 25, "t3": 40]))
        XCTAssertEqual(planted(two)?.typeId, "t3")
        XCTAssertEqual(planted(two)?.cost, 40)
        // 最後一趟太短、換不到一份
        var state = TribeSample.have(["t1": 25])
        state.days[Sample.key(2)] = November.day(November.bean(2, 8, 0, len: 0.5, typeId: "t2"))
        let short = GuideSample.shot(state)
        XCTAssertEqual(planted(short)?.goods, .grain)
        XCTAssertEqual(planted(short)?.cost, 25)
        // 唯一有存貨的標籤刪掉了：物資還在，照樣蓋得成
        var gone = TribeSample.have(["t1": 25])
        TreeSample.remove("t1", from: &gone)
        XCTAssertEqual(planted(GuideSample.shot(gone))?.goods, .grain)
        XCTAssertEqual(planted(GuideSample.shot(gone))?.cost, 25)
    }

    func test拆過樹點過原檔讀不懂都不帶價錢照舊() {
        let state = TribeSample.have(["t1": 60])
        let lit = TreeLog(nodes: ["rite:0:t1": TreeBuy(parts: ["t1": 30], time: GuideSample.now)])
        let shots = [
            GuideSample.shot(state, marks: [3: GuideSample.now]),
            GuideSample.shot(state, tree: lit),
            GuideSample.shot(state, marks: nil),
        ]
        for shot in shots {
            XCTAssertNil(shot.step)
            XCTAssertEqual(GuideSample.small(shot)?.cost, 50)
        }
        // 以前點過付的 30 份退回來了：60 份都在
        XCTAssertEqual(GuideSample.small(shots[1])?.canStart, true)
    }

    func test舊使用者地上有東西不帶() {
        let state = TribeSample.have(["t1": 300])
        let house = TribeSample.plot("t1", tier: 1)
        let marks = [0: GuideSample.now]
        XCTAssertNil(GuideSample.shot(state, plots: [0: house], marks: marks).step)
        // 以前收過好幾趟、付滿 50 份蓋的一樣小東西
        let more = TribeSample.have(["t1": 400])
        let old = GuideSample.shot(more, plots: [0: GuideSample.first(50)], marks: marks)
        XCTAssertNil(old.step)
        XCTAssertEqual(GuideSample.small(old)?.cost, 50)
    }

    func test第一樣蓋好到下一筆紀錄之前是第三步() {
        let marks = [4: GuideSample.now]
        for minutes in [25, 60] {
            var state = TribeSample.have(["t1": minutes])
            let paid = min(minutes, 50)
            let plots = [4: GuideSample.first(paid)]
            let shot = GuideSample.shot(state, plots: plots, marks: marks)
            XCTAssertEqual(built(shot)?.typeId, "t1")
            XCTAssertEqual(built(shot)?.paid, paid)
            XCTAssertEqual(GuideSample.balance(shot), minutes - paid)
            // 之後就是平常的價錢
            XCTAssertEqual(GuideSample.small(shot)?.cost, 50)
            // 作廢也是一筆紀錄
            var voided = state
            let entry = SyncSample.voided("v1", at: GuideSample.now + Moment.minute)
            voided.days[Sample.key(18)] = DayRecord(beans: [], voids: [entry])
            XCTAssertNil(GuideSample.shot(voided, plots: plots, marks: marks).step)
            state.days[Sample.key(19)] = November.day(November.bean(19, 8, 0, len: 25))
            XCTAssertNil(GuideSample.shot(state, plots: plots, marks: marks).step)
        }
    }

    func test第一樣搬走又蓋一樣就結束() {
        let state = TribeSample.have(["t1": 25])
        let time = GuideSample.now
        let one = [4: GuideSample.first(25)]
        XCTAssertNil(GuideSample.shot(state, plots: one, marks: [4: time, 5: time]).step)
        let two = [4: GuideSample.first(25), 5: TribeSample.plot("t2", tier: 0)]
        XCTAssertNil(GuideSample.shot(state, plots: two, marks: [4: time, 5: time]).step)
    }

    func test價錢夾在一份到平常的價錢() {
        XCTAssertEqual(TribeGuide.price(balance: 0, usual: 50), 1)
        XCTAssertEqual(TribeGuide.price(balance: 25, usual: 50), 25)
        XCTAssertEqual(TribeGuide.price(balance: 999, usual: 50), 50)
        XCTAssertEqual(TreeRule.costRange(tier: 0), 1 ... 50)
        // 大房子的範圍沒動
        XCTAssertEqual(TreeRule.costRange(tier: 1), 70 ... 100)
    }
}
