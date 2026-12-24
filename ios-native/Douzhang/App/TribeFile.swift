import Foundation

/// 部落的擺法在手機上的那個檔，做法照 TripFile。讀不懂的原檔不蓋掉，搬到旁邊留著：
/// 之後讀得懂了（換了新版 app、那時候只是手機還鎖著）就合回來。
struct TribeFile {
    static let name = "tribe.v2.json"
    /// 第一版的檔：只在升級時讀一次，不再寫
    static let oldName = "tribe.v1.json"
    /// 最多留幾份讀不懂的。滿了就不寫新的：寧可這次的只留在記憶體，也不丟掉舊的
    private static let slots = 1 ... 9

    enum Found {
        /// 還沒有檔，不算失敗
        case missing
        case saved(TribeSaved)
        /// 只有第一版的檔，換算成新版的樣子：小本子要當場存一份
        case upgraded(TribeSaved)
        /// 檔在，但讀不到或讀不懂
        case unread
    }

    let folder: URL

    private var url: URL {
        folder.appendingPathComponent(TribeFile.name)
    }

    private var oldURL: URL {
        folder.appendingPathComponent(TribeFile.oldName)
    }

    static func copyName(_ slot: Int) -> String {
        "tribe.v2.unread-\(slot).json"
    }

    /// 新版的檔在（不管讀不讀得懂）就只看它；不在才看第一版，讀得懂就升級。
    /// 旁邊留著讀不懂的原檔時不升級：那幾份比第一版新，升級出來的舊擺法會跟它們搶。
    func read() -> Found {
        if FileManager.default.fileExists(atPath: url.path) {
            guard let saved = TribeFile.saved(at: url) else { return .unread }
            return .saved(saved)
        }
        guard copies.isEmpty,
              let old = TribeFile.decode(TribeSavedOld.self, at: oldURL) else { return .missing }
        var made = TribeSaved()
        made.plots = TribeUpgrade.plots(fromBuiltAt: old.builtAt)
        made.seenCards = old.seenCards
        made.seenOracleWeek = old.seenOracleWeek
        return .upgraded(made)
    }

    /// 讀不到、不是這種檔、版本比自己新（TribeSaved 自己擋）都回 nil。
    static func saved(at url: URL) -> TribeSaved? {
        decode(TribeSaved.self, at: url)
    }

    private static func decode<Kind: Decodable>(_ kind: Kind.Type, at url: URL) -> Kind? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(kind, from: data)
    }

    func write(_ saved: TribeSaved) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(saved).write(to: url, options: .atomic)
    }

    /// 清除所有資料時叫：第一版的檔留著的話舊資料還在手機上（安全標準 P5）。
    func removeOld() throws {
        guard FileManager.default.fileExists(atPath: oldURL.path) else { return }
        try FileManager.default.removeItem(at: oldURL)
    }

    // MARK: 讀不懂的原檔

    private var places: [URL] {
        TribeFile.slots.map { folder.appendingPathComponent(TribeFile.copyName($0)) }
    }

    /// 留在旁邊的那幾份。
    var copies: [URL] {
        places.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// 用搬的：讀不到內容也搬得動，中途被收掉也不會少一份。
    func setAside() throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let taken = copies
        guard let free = places.first(where: { !taken.contains($0) }) else {
            throw CocoaError(.fileWriteFileExists)
        }
        try FileManager.default.moveItem(at: url, to: free)
    }
}
