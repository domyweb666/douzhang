import Foundation

/// 遊戲層存在手機上的那一點點（第二版）：每塊地上蓋了什麼、每塊地最後一次動的時刻、
/// 看過的建議卡、看過的那一週神諭。
/// 少了哪一欄都讀得進來（當成空的），之後加欄位舊檔不會壞。檔裡的版本欄叫 v。
struct TribeSaved: Codable, Equatable {
    var version = 2
    var plots: [Int: TribePlot] = [:]
    /// 每塊地最後一次動的時刻（整毫秒），拆掉的也留著：同步靠它比誰後改（2026-12-22 加）
    var marks: [Int: Millis] = [:]
    var seenCards: [String] = []
    var seenOracleWeek = ""

    enum CodingKeys: String, CodingKey {
        case version = "v"
        case plots, marks, seenCards, seenOracleWeek
    }
}

extension TribeSaved {
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        version = try box.decodeIfPresent(Int.self, forKey: .version) ?? 2
        plots = try box.decodeIfPresent([Int: TribePlot].self, forKey: .plots) ?? [:]
        marks = try box.decodeIfPresent([Int: Millis].self, forKey: .marks) ?? [:]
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
