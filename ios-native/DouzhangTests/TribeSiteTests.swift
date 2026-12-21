@testable import Douzhang
import XCTest

/// 正在蓋的那一棟：只看這一棟自己的分鐘，村子頁挑哪一棟、收下一顆長高多少、寫什麼字。
final class TribeSiteTests: XCTestCase {
    private func work(_ days: Int, len: Double, built: Int) throws -> TribeLine {
        let state = TribeSample.daily(days, len: len, typeId: "t2")
        return try XCTUnwrap(TribeSample.line(state, "t2", built: built))
    }

    func test進度只算這一棟自己的分鐘() throws {
        // 一共 600 分：第一棟用掉 300，第二棟要 900、有 300
        let first = try work(2, len: 300, built: 0)
        XCTAssertEqual([first.have, first.cost, first.share], [300, 300, 1])
        let second = try work(2, len: 300, built: 1)
        XCTAssertEqual(second.tier, 2)
        XCTAssertEqual([second.have, second.cost], [300, 900])
        XCTAssertEqual(second.share, 1.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(WordsTribeUI.siteAmount(second), "300 / 900 分鐘")
    }

    func test蓋過但番茄被刪掉時不會變負的() throws {
        let short = try work(1, len: 100, built: 1)
        XCTAssertEqual(short.have, 0)
        XCTAssertEqual(short.share, 0)
    }

    func test三棟都蓋好就停在第三棟() throws {
        let done = try work(12, len: 300, built: 3)
        XCTAssertEqual(done.tier, 3)
        XCTAssertEqual(done.share, 1)
    }

    func test正在蓋的是現在的標籤別條蓋滿了先收那條() {
        var state = TribeSample.oneDay([
            November.bean(3, 9, 0, len: 25),
            November.bean(3, 10, 0, len: 50, typeId: "t2"),
        ])
        XCTAssertEqual(TribeSample.shot(state).site(typeId: "t1")?.id, "t1")
        XCTAssertEqual(TribeSample.shot(state).site(typeId: "t2")?.id, "t2")
        state.days[Sample.key(4)] = November.day(November.bean(4, 8, 0, len: 300, typeId: "t2"))
        XCTAssertEqual(TribeSample.shot(state).site(typeId: "t1")?.id, "t2")
        XCTAssertEqual(TribeSample.shot(state, built: ["t2": 1]).site(typeId: "t1")?.id, "t1")
        // 標籤刪掉了：退回第一條
        XCTAssertEqual(TribeSample.shot(state, built: ["t2": 1]).site(typeId: "gone")?.id, "t1")
    }

    func test第一顆點起營火() throws {
        XCTAssertFalse(TribeSample.shot(Store.blank()).hasFire)
        XCTAssertNil(Tribe.lastStep(Store.blank(), built: [:]))
        let state = TribeSample.oneDay([November.bean(3, 9, 0, len: 25, typeId: "t2")])
        XCTAssertTrue(TribeSample.shot(state).hasFire)
        let step = try XCTUnwrap(Tribe.lastStep(state, built: [:]))
        XCTAssertTrue(step.isFirst)
        XCTAssertEqual(WordsTribeUI.rise(step, raised: false), "村民點起了營火")
    }

    func test最後收下的那顆長高多少() throws {
        let state = TribeSample.oneDay([
            November.bean(3, 11, 0, len: 25, typeId: "t2", flow: 5),
            November.bean(3, 9, 0, len: 60, typeId: "t2"),
        ])
        let step = try XCTUnwrap(Tribe.lastStep(state, built: [:]))
        XCTAssertFalse(step.isFirst)
        XCTAssertEqual([step.minutes, step.gain], [30, 30])
        XCTAssertEqual(step.shareBefore, 0.2, accuracy: 0.0001)
        XCTAssertEqual(step.line.share, 0.3, accuracy: 0.0001)
        XCTAssertEqual(WordsTribeUI.rise(step, raised: false), "工作 30 分，石斧又蓋高了一點")
        XCTAssertEqual(WordsTribeUI.rise(step, raised: true), "石斧蓋好了")
    }

    func test蓋滿了與三棟都好了各寫一句() throws {
        let state = TribeSample.daily(2, len: 200, typeId: "t2")
        let full = try XCTUnwrap(Tribe.lastStep(state, built: [:]))
        XCTAssertEqual(WordsTribeUI.rise(full, raised: false), "工作 3 小時 20 分，石斧蓋滿了")
        let done = try XCTUnwrap(Tribe.lastStep(state, built: ["t2": 3]))
        XCTAssertEqual(WordsTribeUI.rise(done, raised: false), "工作 3 小時 20 分，三棟都蓋好了")
        XCTAssertEqual(done.shareBefore, 1)
    }

    func test一天超過上限的那顆沒有再蓋上去() throws {
        let state = TribeSample.oneDay([
            November.bean(3, 0, 0, len: 600),
            November.bean(3, 12, 0, len: 25, typeId: "t2"),
        ])
        let step = try XCTUnwrap(Tribe.lastStep(state, built: [:]))
        XCTAssertEqual(step.gain, 0)
        XCTAssertEqual(WordsTribeUI.rise(step, raised: false), "工作 25 分，今天的份已經蓋完了")
    }

    func test正在蓋的字用分鐘神的名字只在點開之後() throws {
        let site = try work(1, len: 50, built: 0)
        XCTAssertEqual(WordsTribeUI.siteName(site), "工作的石斧")
        XCTAssertEqual(WordsTribeUI.siteAmount(site), "50 / 300 分鐘")
        XCTAssertEqual(WordsTribeUI.siteDetail(site), "鍛造之神管這一棟。再專注 250 分鐘，就會蓋好。")
        let full = try work(1, len: 300, built: 0)
        XCTAssertEqual(WordsTribeUI.siteAmount(full), "蓋滿了")
        XCTAssertEqual(WordsTribeUI.finish(full), "石斧蓋好了")
    }

    func test蓋到幾成畫幾列() {
        let sprite = PixelSprite(["aaaa", "bbbb", "cccc", "dddd"])
        XCTAssertEqual([0, 0.01, 0.5, 0.99, 1].map(sprite.rowsUp), [0, 1, 2, 3, 4])
        XCTAssertEqual(sprite.lower(0.5).rows, ["cccc", "dddd"])
        XCTAssertEqual(sprite.lower(0).height, 0)
        XCTAssertEqual(sprite.lower(1), sprite)
    }
}
