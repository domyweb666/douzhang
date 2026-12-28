import Foundation

/// 樹頁的截圖走查（270–281、297）：開樹頁，停在哪一種格子上。
extension LaunchOptions {
    enum TreePage: String {
        /// 不選；選第一個還不夠的、蓋得起的、還沒開的、以前的工地、蓋好的
        case plain = "tree"
        case lack = "tree-lack"
        case ready = "tree-ready"
        case shut = "tree-shut"
        case site = "tree-site"
        case built = "tree-built"

        private var state: GroveState? {
            switch self {
            case .plain: nil
            case .lack: .open
            case .ready: .ready
            case .shut: .shut
            case .site: .site
            case .built: .built
            }
        }

        /// 要選著的那一樣。還不夠的挑最後一個：不會剛好是村民挑的那一樣，也看得到捲過去
        func item(in shot: TribeSnapshot?) -> GroveItem? {
            let cells = shot?.grove.cells.filter { $0.state == state } ?? []
            return (self == .lack ? cells.last : cells.first)?.item
        }
    }

    static var treePage: TreePage? {
        TreePage(rawValue: value("DOUZHANG_PAGE"))
    }
}
