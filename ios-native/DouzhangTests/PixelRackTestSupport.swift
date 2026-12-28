@testable import Douzhang

extension PixelRackGot {
    /// 地上沒蓋東西、只有樹上點過的。
    static func find(_ state: AppState, tree: TreeLog) -> PixelRackGot? {
        find(state, sheet: TribeSheet(tree: tree))
    }
}
