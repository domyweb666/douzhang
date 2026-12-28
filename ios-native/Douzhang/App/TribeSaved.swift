import Foundation

/// 遊戲層存在手機上的那一點點：每塊地上蓋了什麼、每塊地最後一次動的時刻、
/// 樹上點過的節點與換物資的紀錄、看過的建議卡、看過的那一週神諭。
/// 少了哪一欄都讀得進來（當成空的），之後加欄位舊檔不會壞。檔裡的版本欄叫 v。
/// 檔名還是 tribe.v2.json；v 寫 3 是 2026-12-24 加了樹的那兩欄與地塊的 cost，2 的檔照讀。
/// v 寫 4 是 2026-12-28 地塊多 item、加了 carry 與 pin，3 的檔照讀、不換算；
/// 第一次寫 4 之前小本子會把原檔抄一份（TribeFile.keepOld）。
struct TribeSaved: Codable, Equatable {
    /// 這個 app 讀得懂的最新一版
    static let formatVersion = 4

    var version = TribeSaved.formatVersion
    var plots: [Int: TribePlot] = [:]
    /// 每塊地最後一次動的時刻（整毫秒），拆掉的也留著：同步靠它比誰後改（2026-12-22 加）
    var marks: [Int: Millis] = [:]
    /// 樹上點過的節點，鍵是 TreeKey.text（2026-12-24 加）
    var nodes: [String: TreeBuy] = [:]
    /// 換物資的紀錄，鍵是換的那一刻的整毫秒（2026-12-24 加）
    var swaps: [String: TreeSwap] = [:]
    /// 每一趟先裝哪種物資，鍵是趟的編號（2026-12-28 加）
    var carry: [String: [GroveLoad]] = [:]
    /// 釘的下一樣；沒有是村民挑（2026-12-28 加）
    var pin: GrovePin?
    /// 讀不懂、丟掉的那幾塊地（不寫進檔）
    var broken: Set<Int> = []
    var seenCards: [String] = []
    var seenOracleWeek = ""

    enum CodingKeys: String, CodingKey {
        case version = "v"
        case plots, marks, nodes, swaps, carry, pin, seenCards, seenOracleWeek
    }
}

extension TribeSaved {
    /// 要存的擺法；看過的卡與神諭另外填。
    init(_ sheet: TribeSheet) {
        plots = sheet.plots
        marks = sheet.marks
        nodes = sheet.tree.nodes
        swaps = sheet.tree.swaps
        carry = sheet.carry
        pin = sheet.pin
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        version = try box.decodeIfPresent(Int.self, forKey: .version) ?? 2
        // 比自己新的整檔不讀：讀了再存會把看不懂的欄位丟掉。小本子會把原檔留在旁邊（TribeFile）
        guard version <= TribeSaved.formatVersion else {
            throw DecodingError.dataCorruptedError(
                forKey: .version,
                in: box,
                debugDescription: "newer"
            )
        }
        // 一塊地寫壞只丟那一塊，不拖垮整個檔
        let found = try box.decodeIfPresent([Int: TribeLoose<TribePlot>].self, forKey: .plots)
        plots = (found ?? [:]).compactMapValues(\.value)
        broken = Set((found ?? [:]).filter { $0.value.value == nil }.keys)
        marks = try box.decodeIfPresent([Int: Millis].self, forKey: .marks) ?? [:]
        // 這兩欄整個不是字典也只當空的，不拖垮地塊
        let nodes = try? box.decodeIfPresent([String: TribeLoose<TreeBuy>].self, forKey: .nodes)
        let swaps = try? box.decodeIfPresent([String: TribeLoose<TreeSwap>].self, forKey: .swaps)
        self.nodes = (nodes ?? [:]).compactMapValues(\.value)
        self.swaps = (swaps ?? [:]).compactMapValues(\.value)
        if version >= GroveCarry.sinceVersion {
            let carry = try? box.decode([String: TribeLoose<[GroveLoad]>].self, forKey: .carry)
            self.carry = (carry ?? [:]).compactMapValues(\.value)
            pin = try? box.decode(GrovePin.self, forKey: .pin)
        }
        seenCards = try box.decodeIfPresent([String].self, forKey: .seenCards) ?? []
        seenOracleWeek = try box.decodeIfPresent(String.self, forKey: .seenOracleWeek) ?? ""
    }

    /// 這個檔是第 4 版以前寫的。
    var isOld: Bool {
        version < TribeSaved.formatVersion
    }

    /// 檔裡的擺法，清理過的：地塊過 GroveItem.clean、範圍外的時刻丟掉、樹整理一次。
    /// 加時刻這一欄之前存的檔，地塊沒有時刻：補上（只在記憶體，不因此寫檔）。
    var sheet: TribeSheet {
        let range = 0 ..< TribeRule.plotCount
        var read = TribeSheet(plots: GroveItem.clean(plots, marks: marks))
        // 寫壞的那一塊連時刻都不留：留著等於拆掉了，別台好的那一份也會跟著不見
        let odd = plots.filter { $0.value.item.map { GroveItem($0) == nil } ?? false }
        let lost = broken.union(odd.keys)
        read.marks = marks.filter { range.contains($0.key) && !lost.contains($0.key) }
        read.marks = TribeJoin.filled(read).marks
        read.tree = TreeJoin.settled(TreeLog(nodes: nodes, swaps: swaps))
        read.carry = GroveCarry.settled(carry)
        read.pin = GroveCarry.settled(pin)
        return read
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
