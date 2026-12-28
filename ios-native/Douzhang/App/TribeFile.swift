import Foundation

/// 部落的擺法在手機上的那個檔，做法照 TripFile。讀不懂的原檔不蓋掉，搬到旁邊留著：
/// 之後讀得懂了（換了新版 app、那時候只是手機還鎖著）就合回來。
struct TribeFile {
    static let name = "tribe.v2.json"
    /// 第一版的檔：只在升級時讀一次，不再寫
    static let oldName = "tribe.v1.json"
    /// 第一次寫第 4 版之前照抄的原檔。app 自己不讀它，留著萬一要救資料；清除所有資料時刪
    static let backupName = "tribe.v3-backup.json"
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

    private var backupURL: URL {
        folder.appendingPathComponent(TribeFile.backupName)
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

    // MARK: 升到第 4 版之前的原檔

    /// 那個位置是個檔才算抄過。
    private var hasBackup: Bool {
        var isFolder: ObjCBool = false
        let path = backupURL.path
        return FileManager.default.fileExists(atPath: path, isDirectory: &isFolder)
            && !isFolder.boolValue
    }

    /// 現在的檔照抄一份，一個字都不改；抄過了就不蓋（那份是最早的）。抄不成丟錯，叫的人就不准寫。
    func keepOld() throws {
        guard !hasBackup, FileManager.default.fileExists(atPath: url.path) else { return }
        try Data(contentsOf: url).write(to: backupURL, options: .atomic)
    }

    /// 清除所有資料時叫（安全標準 P5）。
    func removeBackup() throws {
        guard hasBackup else { return }
        try FileManager.default.removeItem(at: backupURL)
    }

    /// 旁邊的那一份用不到了（合回來存成了、或要清除）：刪掉。
    /// 它是第 3 版以前的、又還沒抄過原檔，就留著當那一份；清除時接著由 removeBackup 刪。
    func retire(_ copy: URL) throws {
        if !hasBackup, TribeFile.saved(at: copy)?.isOld == true {
            try FileManager.default.moveItem(at: copy, to: backupURL)
        } else {
            try FileManager.default.removeItem(at: copy)
        }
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
