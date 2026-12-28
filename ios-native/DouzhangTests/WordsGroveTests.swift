@testable import Douzhang
import XCTest

/// 樹頁的字，與說明卡那顆鈕、進度條怎麼從一格變出來。
final class WordsGroveTests: XCTestCase {
    private let well = GroveItem(god: .earth, tier: 2)

    private func cell(
        _ state: GroveState,
        need: [TribeGoods: Int] = [.grain: 240, .wood: 160],
        lack: [TribeGoods: Int] = [:]
    ) -> GroveCell {
        GroveCell(item: well, state: state, need: need, lack: lack)
    }

    func test格子的小字() {
        XCTAssertEqual(WordsGrove.under(cell(.built, need: [:])), "蓋好了")
        XCTAssertEqual(WordsGrove.under(cell(.ready)), "蓋得起")
        XCTAssertEqual(WordsGrove.under(cell(.open, lack: [.wood: 32, .grain: 120])), "差 152")
        XCTAssertEqual(WordsGrove.under(cell(.site)), "蓋到一半")
        XCTAssertEqual(WordsGrove.under(cell(.shut)), "400 份")
    }

    func test讀屏念的整句() {
        let short = cell(.open, lack: [.wood: 32, .grain: 120])
        XCTAssertEqual(
            WordsGrove.spoken(short, how: .own),
            "水井，第 2 排，還差穀子 120 份、木頭 32 份，你釘的"
        )
        XCTAssertEqual(WordsGrove.spoken(cell(.shut), how: nil), "水井，第 2 排，還沒開")
        XCTAssertEqual(WordsGrove.spoken(cell(.ready), how: .auto), "水井，第 2 排，蓋得起，村民挑的")
    }

    func test排的標題一樣都沒蓋好就不寫() {
        XCTAssertEqual(WordsGrove.rank(2), "第 2 排　站穩")
        XCTAssertNil(WordsGrove.rankNote(1, isOpen: true, built: 0))
        XCTAssertEqual(WordsGrove.rankNote(2, isOpen: true, built: 2), "蓋好 2 樣")
        XCTAssertEqual(WordsGrove.rankNote(2, isOpen: false, built: 0), "第 1 排蓋好 3 樣就開")
    }

    func test說明卡六種鈕() {
        let own = GroveNext(item: well, how: .own)
        let auto = GroveNext(item: well, how: .auto)
        func ask(_ state: GroveState, _ next: GroveNext, give: Int = 0) -> GroveAsk? {
            GroveAsk.make(cell(state), next: next, canGive: give)
        }
        XCTAssertEqual(ask(.ready, own), .plant)
        XCTAssertEqual(ask(.open, auto), .pin)
        XCTAssertEqual(ask(.open, own), .pinned)
        XCTAssertEqual(ask(.site, own, give: 5), .send)
        XCTAssertEqual(ask(.site, auto), .pin)
        XCTAssertEqual(ask(.shut, auto), .shut(1))
        XCTAssertNil(ask(.built, auto))
        XCTAssertEqual(WordsGrove.ask(.shut(1)), "第 1 排蓋好 3 樣就開")
        XCTAssertFalse(GroveAsk.pinned.isActive)
        XCTAssertFalse(GroveAsk.shut(1).isActive)
    }

    func test進度條差的比要的多也不會變負() {
        let made = GroveNeedLook.list(need: [.wood: 160, .grain: 240], lack: [.wood: 200])
        XCTAssertEqual(made.map(\.goods), [.grain, .wood])
        XCTAssertEqual(made.map(\.tail), ["240 份，夠了", "還差 200"])
        XCTAssertEqual(made.map(\.share), [1, 0])
    }

    func test三十樣都有效果那一句而且不寫零() {
        for item in GroveTable.items {
            let line = WordsGrove.effect(item, isBuilt: false)
            XCTAssertTrue(line.hasSuffix("。"), line)
            XCTAssertGreaterThan(line.count, "蓋好之後：。".count, line)
            XCTAssertFalse(line.contains(" 0 "), line)
        }
        XCTAssertEqual(WordsGrove.effect(well, isBuilt: false), "蓋好之後：之後的房子，穀子少一成五。")
        XCTAssertEqual(
            WordsGrove.effect(GroveItem(god: .stars, tier: 2), isBuilt: true),
            "有的效果：之後的房子，木頭少一成。每天第一趟多 10 份。"
        )
    }
}
