import SwiftUI

private struct FolkPorterKey: EnvironmentKey {
    static let defaultValue: Int? = nil
}

extension EnvironmentValues {
    /// 鈴響時頭上舉著籃子的是第幾個村民（SackPlace.porter 挑）；這趟沒有包是 nil。
    /// 用環境值傳進 PixelField，跟 folkCheers 同一條路
    var folkPorter: Int? {
        get { self[FolkPorterKey.self] }
        set { self[FolkPorterKey.self] = newValue }
    }
}
