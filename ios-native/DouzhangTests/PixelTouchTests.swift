@testable import Douzhang
import XCTest

/// 點下去算誰的：精怪、地塊。
@MainActor
final class PixelTouchTests: XCTestCase {
    /// 記下叫到誰
    private final class Log {
        var calls: [String] = []
    }

    private let log = Log()
    private let grid = PixelFieldGrid(
        size: CGSize(width: 393, height: 874),
        horizonY: 562,
        displayScale: 3
    )

    private func makeField(spirits: [TribeSpiritKind] = []) -> PixelField {
        let record = log
        var field = PixelField(
            era: .stone,
            plots: Array(repeating: .empty, count: TribeRule.plotCount),
            folk: 3,
            hasFire: true,
            spirits: spirits,
            learned: [],
            horizonY: 562,
            label: { _ in "" },
            onTap: { record.calls.append("plot-\($0)") }
        )
        field.onSpirit = { record.calls.append($0.rawValue) }
        // 停著：精怪固定在 roamRest 那一刻的位置
        field.paused = true
        return field
    }

    private func center(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }

    func test沒有精怪時點得到地塊() {
        let field = makeField()
        field.touch(center(grid.frame(of: 7)), grid: grid)
        XCTAssertEqual(log.calls, ["plot-7"])
    }

    func test精怪疊在地塊前面() {
        let field = makeField(spirits: [.chatter])
        let rest = Tokens.TribeArt.roamRest
        field.touch(center(grid.frame(of: .chatter, time: rest)), grid: grid)
        XCTAssertEqual(log.calls, [TribeSpiritKind.chatter.rawValue])
    }
}
