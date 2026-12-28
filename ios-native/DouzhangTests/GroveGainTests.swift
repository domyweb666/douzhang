@testable import Douzhang
import XCTest

/// 收下那一趟面板的兩行、S 級多給的祭典畫面、以前點過的節點不會變成白拿（LL 規格 1.2、1.6）。
final class GroveGainTests: XCTestCase {
    private func gain(_ state: AppState, _ sheet: TribeSheet) -> TribeGain? {
        Tribe.lastGain(state, tally: GroveTally(state, sheet: sheet), sheet: sheet)
    }

    private func sum(_ shares: [GroveShare]) -> Int {
        shares.reduce(0) { $0 + $1.amount }
    }

    /// 兩行加起來就是總數，每一種物資也對得上整趟的分法。
    func test面板兩行加起來等於整趟() throws {
        let made = SackSample.hourly("CBAS", from: 6)
        let state = TribeSample.oneDay(made)
        let last = try XCTUnwrap(made.last)
        let both = [GroveSample.load(.wood, 20), GroveSample.load(.clay, 9)]
        for loads in [[], [GroveSample.load(.wood, 10)], both] {
            var sheet = TribeSheet()
            if !loads.isEmpty {
                sheet.carry[Tribe.key(of: last)] = loads
            }
            let found = try XCTUnwrap(gain(state, sheet))
            XCTAssertGreaterThan(sum(found.more), 0)
            XCTAssertEqual(sum(found.sure) + sum(found.more), found.amount)
            let all = Grove.spread(found.amount, typeId: "t1", loads: loads)
            for (goods, amount) in all {
                let parts = (found.sure + found.more).filter { $0.goods == goods }
                XCTAssertEqual(sum(parts), amount)
            }
        }
    }

    /// S 級多一種還沒有的畫面，以前買過的跳過；別的等級沒有。
    func test拿到S級多一種還沒有的祭典() {
        let best = TribeSample.oneDay(SackSample.hourly("CBAS", from: 6))
        let first = gain(best, TribeSheet())
        XCTAssertEqual(first?.sack?.grade, .s)
        XCTAssertEqual(first?.show, TreeShow.allCases.first)
        let owned = TreeSample.log([TreeSample.key("t1", .rite, 0)])
        let second = gain(best, TribeSheet(tree: owned))
        XCTAssertNotNil(second?.show)
        XCTAssertNotEqual(second?.show, .flowers)
        let plain = TribeSample.oneDay(SackSample.hourly("CBA", from: 6))
        XCTAssertNil(gain(plain, TribeSheet())?.show)
    }

    /// 節點不管以前付多少、付了沒有，份數都一樣；沒付過的技術也蓋不出房子的折扣
    func test節點付多少都不影響餘額() {
        let state = TreeSample.state(["t1": 500])
        var sheet = TribeSheet(tree: TreeSample.log([
            TreeSample.key("t1", .tech, 1), TreeSample.key("t1", .rite, 0),
        ]))
        let plain = GroveTally(state, sheet: TribeSheet()).flow.raw
        XCTAssertEqual(GroveTally(state, sheet: sheet).flow.raw, plain)
        sheet.tree.nodes = sheet.tree.nodes.mapValues { TreeBuy(parts: [:], time: $0.time) }
        XCTAssertEqual(GroveTally(state, sheet: sheet).flow.raw, plain)
        let well = GroveItem(god: .earth, tier: 2)
        XCTAssertEqual(GroveLand(plots: [:], tree: sheet.tree).price(well), well.base)
    }
}
