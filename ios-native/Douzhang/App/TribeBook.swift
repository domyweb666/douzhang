import Foundation
import Observation
import os

/// 遊戲層存在手機上的那一點點：每條線每一棟蓋好的時刻、看過的建議卡、看過的那一週神諭。
/// 少了哪一欄都讀得進來（當成空的），之後加欄位舊檔不會壞。
struct TribeSaved: Codable, Equatable {
    var builtAt: [String: [Millis]] = [:]
    var seenCards: [String] = []
    var seenOracleWeek = ""
}

extension TribeSaved {
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        builtAt = try box.decodeIfPresent([String: [Millis]].self, forKey: .builtAt) ?? [:]
        seenCards = try box.decodeIfPresent([String].self, forKey: .seenCards) ?? []
        seenOracleWeek = try box.decodeIfPresent(String.self, forKey: .seenOracleWeek) ?? ""
    }
}

/// 部落的小本子。神力、時代、精怪、部落史都是從番茄算的（Tribe.snapshot），這裡只記算不出來的。
/// 存成 Application Support 裡一個小 JSON：不進備份檔、不進同步，跟狀態檔無關。
/// 讀不懂就當空的；換手機或重裝後蓋了幾棟會歸零，神力都還在，可以再蓋。
/// folder 傳 nil 就只放在記憶體；defaults 傳 nil 開關就不存（測試用）。
@MainActor
@Observable
final class TribeBook {
    static let fileName = "tribe.v1.json"
    static let onKey = "tribe.isOn"
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "tribe")

    /// 每條線蓋了幾棟（typeId → 0 到 3）
    private(set) var built: [String: Int] = [:]
    /// 每條線每一棟蓋好的時刻，照蓋的先後
    private(set) var builtAt: [String: [Millis]] = [:]
    /// 看過的建議卡
    private(set) var seenCards: Set<TribeSpiritKind> = []
    /// 看過的那一週神諭（那週週一的日期鍵）；還沒看過任何一週是空字串
    private(set) var seenOracleWeek = ""
    private var storedOn: Bool
    @ObservationIgnored private let folder: URL?
    @ObservationIgnored private let defaults: UserDefaults?

    /// 遊戲層開關，預設開。關掉後畫面上看不到任何遊戲層的東西；蓋過的照樣留著。
    var isOn: Bool {
        get {
            storedOn
        }
        set {
            storedOn = newValue
            defaults?.set(newValue, forKey: TribeBook.onKey)
        }
    }

    init(folder: URL?, defaults: UserDefaults? = .standard) {
        self.folder = folder
        self.defaults = defaults
        storedOn = defaults?.object(forKey: TribeBook.onKey) as? Bool ?? true
        apply(TribeBook.read(folder))
    }

    /// 正式用的那一本：跟狀態檔同一個資料夾（截圖走查時是指定的那個資料夾）。
    static func standard() -> TribeBook {
        TribeBook(folder: LaunchOptions.dataFolder ?? URL.applicationSupportDirectory)
    }

    /// 在這條線蓋下一棟，記下時刻。三棟都蓋了就不動。
    /// 神力夠不夠、時代到了沒，這裡不知道：畫面只在那條線是 canBuild 時叫（或用下面那個）。
    func build(_ typeId: String, now: Millis) {
        let times = builtAt[typeId] ?? []
        guard times.count < TribeRule.tiers else { return }
        builtAt[typeId] = times + [now]
        built[typeId] = times.count + 1
        save()
    }

    /// 同上，先看這條線現在能不能蓋；不能就不動。
    func build(_ line: TribeLine, now: Millis) {
        guard line.next == .canBuild else { return }
        build(line.id, now: now)
    }

    func hasSeenCard(_ kind: TribeSpiritKind) -> Bool {
        seenCards.contains(kind)
    }

    /// 建議卡打開看過了。
    func markCardSeen(_ kind: TribeSpiritKind) {
        guard seenCards.insert(kind).inserted else { return }
        save()
    }

    /// 這一週的神諭還沒看過。沒有神諭回 false。
    func isOracleNew(_ oracle: TribeOracle?) -> Bool {
        guard let oracle else { return false }
        return oracle.weekKey != seenOracleWeek
    }

    /// 這一週的神諭看過了。
    func markOracleSeen(_ weekKey: String) {
        guard weekKey != seenOracleWeek else { return }
        seenOracleWeek = weekKey
        save()
    }

    /// 清除所有資料時一起清掉。開關不動。
    func reset() {
        apply(TribeSaved())
        save()
    }

    private var url: URL? {
        folder?.appendingPathComponent(TribeBook.fileName)
    }

    private func apply(_ saved: TribeSaved) {
        builtAt = saved.builtAt.mapValues { Array($0.prefix(TribeRule.tiers)) }
        built = builtAt.mapValues(\.count)
        seenCards = Set(saved.seenCards.compactMap { TribeSpiritKind(rawValue: $0) })
        seenOracleWeek = saved.seenOracleWeek
    }

    private var saved: TribeSaved {
        var made = TribeSaved()
        made.builtAt = builtAt
        made.seenCards = seenCards.map(\.rawValue).sorted()
        made.seenOracleWeek = seenOracleWeek
        return made
    }

    /// 沒有檔、讀不到、讀不懂都當空的。
    private static func read(_ folder: URL?) -> TribeSaved {
        guard let url = folder?.appendingPathComponent(fileName),
              let data = try? Data(contentsOf: url),
              let found = try? JSONDecoder().decode(TribeSaved.self, from: data) else {
            return TribeSaved()
        }
        return found
    }

    /// 寫不進去只記一行：這一次蓋的還在記憶體裡，下次再寫。
    private func save() {
        guard let url, let folder else { return }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONEncoder().encode(saved).write(to: url, options: .atomic)
        } catch {
            let kind = String(describing: type(of: error))
            TribeBook.log.error("tribe book not saved: \(kind, privacy: .public)")
        }
    }
}
