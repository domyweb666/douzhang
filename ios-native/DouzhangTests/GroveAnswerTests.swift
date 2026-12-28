@testable import Douzhang
import XCTest

/// 隨機的幾局，每一個數都要跟 logic.js 一樣（GroveAnswers+1 到 +4，gen_answers.mjs 產生）。
final class GroveAnswerTests: XCTestCase {
    private struct Answer: Decodable {
        var raw: [Int]
        var bonus: [Int]
        var extra: [Int]
        var open: Int
        var land: [Int]
        var how: String
        var item: String
        var plan: [GroveLoad]
        var cells: String
        var price: [[Int]]
    }

    private var rounds: [String] {
        GroveAnswers1.rounds + GroveAnswers2.rounds + GroveAnswers3.rounds + GroveAnswers4.rounds
    }

    func test每一局跟參考答案一樣() throws {
        XCTAssertEqual(rounds.count, 8)
        for (index, text) in rounds.enumerated() {
            try check(text, name: "第 \(index) 局")
        }
    }

    private func check(_ text: String, name: String) throws {
        let answer = try JSONDecoder().decode(Answer.self, from: Data(text.utf8))
        let object = try XCTUnwrap(BackupTribe.parsed(text), name)
        let file = try JSONSerialization.data(withJSONObject: XCTUnwrap(object["file"]))
        let sheet = try XCTUnwrap(TribeWire.sheet(file), name)
        let state = try state(object["trips"])
        let trips = Grove.trips(state, sacks: Tribe.sacks(state))
        let land = GroveLand(plots: sheet.plots, tree: sheet.tree)
        let have = Grove.raw(trips, sheet: sheet, land: land)
        let shot = Grove.shot(land: land, raw: have, pin: sheet.pin)
        XCTAssertEqual(trips.map(\.extra), answer.extra, name)
        XCTAssertEqual(Grove.bonuses(trips, land: land, tree: sheet.tree), answer.bonus, name)
        XCTAssertEqual(TribeGoods.allCases.map { have[$0] }, answer.raw, name)
        XCTAssertEqual(land.openRows, answer.open, name)
        XCTAssertEqual(TribeEra.allCases.map { land.landRows($0) }, answer.land, name)
        XCTAssertEqual(String(describing: shot.next.how), answer.how, name)
        XCTAssertEqual(shot.next.item?.text ?? "", answer.item, name)
        XCTAssertEqual(shot.next.loads, answer.plan, name)
        XCTAssertEqual(shot.cells.map { letter($0.state) }.joined(), answer.cells, name)
        XCTAssertEqual(prices(land), answer.price, name)
    }

    /// 六位神的小東西到第 5 棟，主的那種在前。
    private func prices(_ land: GroveLand) -> [[Int]] {
        (0 ... TribeRule.tiers).flatMap { tier in
            GroveTable.gods.map { god -> [Int] in
                let price = land.price(GroveItem(god: god, tier: tier))
                let own = TribeRule.goods(god)
                let other = price.filter { $0.key != own }.map(\.value)
                return [price[own] ?? 0] + other
            }
        }
    }

    private func letter(_ state: GroveState) -> String {
        switch state {
        case .shut: "l"
        case .open: "o"
        case .ready: "r"
        case .site: "s"
        case .built: "b"
        }
    }

    /// 一筆是 [第幾天, 開始, 標籤, 幾分]。
    private func state(_ value: Any?) throws -> AppState {
        var state = TreeSample.state([:], customs: ["t6", "t7"])
        for raw in try XCTUnwrap(value as? [[Any]]) {
            let day = try XCTUnwrap(JSONRead.int(raw[0]))
            let bean = try SackSample.plain(
                at: XCTUnwrap(JSONRead.number(raw[1])),
                len: XCTUnwrap(JSONRead.number(raw[3])),
                typeId: XCTUnwrap(JSONRead.string(raw[2]))
            )
            state.days["2026-12-\(10 + day)", default: DayRecord()].beans.append(bean)
        }
        return state
    }
}
