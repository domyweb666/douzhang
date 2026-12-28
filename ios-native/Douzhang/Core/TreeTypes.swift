import Foundation

/// 科技樹的三欄：學蓋法（主幹）、技術、祭典。rawValue 寫進存檔的鍵，定了就不能改。
enum TreeBranch: String, CaseIterable, Sendable {
    case learn, tech, rite
}

/// 樹上的一顆：哪個標籤那條線、哪一欄、第幾排（0...4，對到那條線的第 row + 1 棟）。
struct TreeNode: Hashable, Sendable {
    var typeId: String
    var branch: TreeBranch
    var row: Int
}

/// 「合」的三顆：犁、曆書、慶典。rawValue 寫進存檔的鍵。
enum TreeJoinKind: String, CaseIterable, Sendable {
    case plow, almanac, feast
}

/// 存檔裡一顆節點的鍵："learn:1:t2"、"tech:0:t1"、"join:plow"。
/// 標籤編號放最後：裡面有冒號也拆得開。
enum TreeKey: Hashable, Sendable {
    case node(TreeNode)
    case join(TreeJoinKind)

    private static let joinWord = "join"
    private static let gap: Character = ":"

    var text: String {
        switch self {
        case let .node(node): "\(node.branch.rawValue):\(node.row):\(node.typeId)"
        case let .join(kind): "\(TreeKey.joinWord):\(kind.rawValue)"
        }
    }

    /// 拆得開、而且寫回去一字不差才算（"learn:01:t1" 不收）。
    /// 排數、標籤編號的長度不對也不收：那是手改的或比自己新的版本寫的。
    init?(_ text: String) {
        let parts = text.split(
            separator: TreeKey.gap,
            maxSplits: 2,
            omittingEmptySubsequences: false
        )
        guard let head = parts.first else { return nil }
        if head == TreeKey.joinWord {
            guard parts.count == 2, let kind = TreeJoinKind(rawValue: String(parts[1])) else {
                return nil
            }
            self = .join(kind)
            return
        }
        guard parts.count == 3, let branch = TreeBranch(rawValue: String(head)),
              let row = Int(parts[1]), String(row) == parts[1], TreeRule.rows.contains(row),
              TreeRule.isTypeId(String(parts[2])) else { return nil }
        self = .node(TreeNode(typeId: String(parts[2]), branch: branch, row: row))
    }
}

/// 點亮一顆付的：哪個標籤付幾份、哪一刻。Codable 是給手機上那個檔用的（TribeSaved）。
struct TreeBuy: Equatable, Codable, Sendable {
    var parts: [String: Int]
    var time: Millis
}

/// 換一次物資：from 給 gave 份、into 拿 got 份。存檔裡 into 那一欄叫 "to"。
struct TreeSwap: Equatable, Codable, Sendable {
    var from: String
    var into: String
    var gave: Int
    var got: Int

    enum CodingKeys: String, CodingKey {
        case from, gave, got
        case into = "to"
    }
}

/// 樹的狀態，跟擺法存在同一份。nodes 的鍵是 TreeKey.text（不認得的也留著）；
/// swaps 的鍵是換的那一刻的整毫秒。
struct TreeLog: Equatable, Sendable {
    var nodes: [String: TreeBuy] = [:]
    var swaps: [String: TreeSwap] = [:]

    var isEmpty: Bool {
        nodes.isEmpty && swaps.isEmpty
    }
}

/// 入口的牌子、換物資、祭典的畫面要看的，每次重新算。
struct TreeShot: Equatable {
    /// 現在蓋得起幾樣（GroveShot.ready）
    var ready = 0
    /// 幾份換一份；還沒學會以物易物是 nil
    var swapRate: Int?
    /// 點過的祭典開了哪些畫面；值是點過的那幾條線的標籤編號（冒煙、發亮只畫那幾條線）
    var shows: [TreeShow: [String]] = [:]
}

/// 換物資成功的結果：給出去哪一種、幾份（鍵是物資的 rawValue）。
struct TreeDone: Equatable {
    var paid: [String: Int]
}
