import Foundation

/// 遊戲層存在手機上的那一點點：每塊地上蓋了什麼、每塊地最後一次動的時刻、
/// 樹上點過的節點與換物資的紀錄、看過的建議卡、看過的那一週神諭。
/// 少了哪一欄都讀得進來（當成空的），之後加欄位舊檔不會壞。檔裡的版本欄叫 v。
/// 檔名還是 tribe.v2.json；v 寫 3 是 2026-12-24 加了樹的那兩欄與地塊的 cost，2 的檔照讀。
struct TribeSaved: Codable, Equatable {
    var version = 3
    var plots: [Int: TribePlot] = [:]
    /// 每塊地最後一次動的時刻（整毫秒），拆掉的也留著：同步靠它比誰後改（2026-12-22 加）
    var marks: [Int: Millis] = [:]
    /// 樹上點過的節點，鍵是 TreeKey.text（2026-12-24 加）
    var nodes: [String: TreeBuy] = [:]
    /// 換物資的紀錄，鍵是換的那一刻的整毫秒（2026-12-24 加）
    var swaps: [String: TreeSwap] = [:]
    var seenCards: [String] = []
    var seenOracleWeek = ""

    enum CodingKeys: String, CodingKey {
        case version = "v"
        case plots, marks, nodes, swaps, seenCards, seenOracleWeek
    }
}

/// 字典裡一筆讀不懂只丟那一筆：樹的狀態跟地塊同一個檔，一顆節點寫壞不能讓房子跟著不見。
private struct TribeLoose<Value: Decodable>: Decodable {
    var value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

extension TribeSaved {
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        version = try box.decodeIfPresent(Int.self, forKey: .version) ?? 2
        plots = try box.decodeIfPresent([Int: TribePlot].self, forKey: .plots) ?? [:]
        marks = try box.decodeIfPresent([Int: Millis].self, forKey: .marks) ?? [:]
        // 這兩欄整個不是字典也只當空的，不拖垮地塊
        let nodes = try? box.decodeIfPresent([String: TribeLoose<TreeBuy>].self, forKey: .nodes)
        let swaps = try? box.decodeIfPresent([String: TribeLoose<TreeSwap>].self, forKey: .swaps)
        self.nodes = (nodes ?? [:]).compactMapValues(\.value)
        self.swaps = (swaps ?? [:]).compactMapValues(\.value)
        seenCards = try box.decodeIfPresent([String].self, forKey: .seenCards) ?? []
        seenOracleWeek = try box.decodeIfPresent(String.self, forKey: .seenOracleWeek) ?? ""
    }
}

/// 第一版的檔（tribe.v1.json）：每條線每一棟蓋好的時刻。只在升級時讀一次，不再寫。
struct TribeSavedOld: Decodable, Equatable {
    var builtAt: [String: [Millis]] = [:]
    var seenCards: [String] = []
    var seenOracleWeek = ""

    enum CodingKeys: String, CodingKey {
        case builtAt, seenCards, seenOracleWeek
    }
}

extension TribeSavedOld {
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        builtAt = try box.decodeIfPresent([String: [Millis]].self, forKey: .builtAt) ?? [:]
        seenCards = try box.decodeIfPresent([String].self, forKey: .seenCards) ?? []
        seenOracleWeek = try box.decodeIfPresent(String.self, forKey: .seenOracleWeek) ?? ""
    }
}
