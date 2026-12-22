import Foundation

/// 出門探險的數字，與編號的對照表。玩法在 .vibe/update-feel-1220/Z-出門探險規格.md。
enum TripRule {
    /// 部落裡最多擺幾樣
    static let shelfMax = 6
    /// 出門紀錄最多留幾筆：多的丟掉編號字串最小的（最舊的）
    static let ordersMax = 4000
    /// 出門紀錄裡番茄編號最多幾個字
    static let orderIdChars = 64

    /// 讀檔與重算時每筆都要查一次，所以先建好表，不用 TripFind(id:) 一個一個比
    static let finds: [String: TripFind] = Dictionary(
        uniqueKeysWithValues: TripFind.all.map { ($0.id, $0) }
    )
    /// 可以擺出來的每一樣：發現與紀念物
    static let items: [String: TripItem] = {
        let all = TripFind.all.map { TripItem.find($0) }
            + TripKeep.allCases.map { TripItem.keep($0) }
        return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }()

    /// 這一樣的路程（分鐘）。深處是近處的兩倍。
    static func minutes(_ find: TripFind) -> Double {
        nearMinutes(find.place) * Double(find.depth)
    }

    /// 部落要有幾個人才去得了。
    static func people(for find: TripFind) -> Int {
        guard find.depth > 1 else { return 1 }
        switch find.place {
        case .river: return 2
        case .forest: return 3
        case .mountain: return 4
        }
    }

    private static func nearMinutes(_ place: TripPlace) -> Double {
        switch place {
        case .river: 15
        case .forest: 25
        case .mountain: 50
        }
    }
}
