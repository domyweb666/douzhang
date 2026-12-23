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

/// 主幹：locked → open（可以學）→ learned（會蓋、地上還沒有）→ site（在蓋）→ built。
/// 技術、祭典：locked → open → done。
enum TreeState: Equatable, Sendable {
    case locked, open, learned, site, built, done
}

/// 樹上的一格（畫面看的）。
struct TreeCell: Equatable, Identifiable {
    var node: TreeNode
    var state: TreeState
    /// 點這一顆要幾份（主幹是學蓋法的價錢）、現在還差幾份（0＝付得起）
    var cost: Int
    var need: Int
    /// 更後面：圖換成「?」
    var isFar: Bool
    /// 工地蓋到幾成；不是工地是 nil
    var share: Double?
    /// 技術給什麼、祭典開哪個畫面
    var perk: TreePerk?
    var show: TreeShow?

    var id: TreeNode {
        node
    }
}

/// 一個標籤一頁。
struct TreeLine: Equatable, Identifiable {
    var stock: TribeStock
    var trunk: [TreeCell]
    var tech: [TreeCell]
    var rite: [TreeCell]
    /// 蓋好的房子＋點過的技術＋點過的祭典
    var lit: Int
    /// 有點得起的節點
    var isHot: Bool
    /// 五棟現在蓋要幾份（已經算進折扣）
    var buildCosts: [Int]

    var id: String {
        stock.id
    }
}

/// 「合」的一顆。parts 是兩邊各付幾份（點過的是當時付的；湊不齊兩邊時只有湊得到的那一邊）。
/// need 只列還不夠的那幾邊，空的＝付得起。waits 是還沒蓋好的那幾棟；
/// 慶典要自訂標籤而一個都沒有時，那一棟的標籤編號是空字串。
struct TreeJoinCell: Equatable, Identifiable {
    var kind: TreeJoinKind
    var state: TreeState
    var parts: [String: Int]
    var need: [String: Int]
    var waits: [TreeNode]

    var id: TreeJoinKind {
        kind
    }
}

/// 整棵樹現在的樣子，每次從地塊與 TreeLog 重新算。
struct TreeShot: Equatable {
    /// 照設定裡標籤的順序；刪掉的標籤沒有那一頁
    var lines: [TreeLine] = []
    var joins: [TreeJoinCell] = []
    /// 現在點得起幾顆（含「合」）
    var ready = 0
    /// 幾份換一份；還沒學會以物易物是 nil
    var swapRate: Int?
    /// 點過的祭典開了哪些畫面；值是點過的那幾條線的標籤編號（冒煙、發亮只畫那幾條線）
    var shows: [TreeShow: [String]] = [:]
}

/// 點亮、換物資成功的結果。paid 是哪個標籤扣了幾份；
/// 換物資的 key 是讓人能換的那一顆（以物易物），paid 只有給出去的那一種。
struct TreeDone: Equatable {
    var key: TreeKey
    var paid: [String: Int]
}
