import Foundation

/// 出門紀錄在手機上的那個檔。讀不懂的原檔不蓋掉，搬到旁邊留著：
/// 之後讀得懂了（換了新版 app、那時候只是手機還鎖著）就合回來。
struct TripFile {
    static let name = "trips.v1.json"
    /// 最多留幾份讀不懂的。滿了就不寫新的：寧可這次的只留在記憶體，也不丟掉舊的
    private static let slots = 1 ... 9

    enum Found {
        /// 還沒有檔，不算失敗
        case missing
        case saved(TripSaved)
        /// 檔在，但讀不到或讀不懂
        case unread
    }

    let folder: URL

    private var url: URL {
        folder.appendingPathComponent(TripFile.name)
    }

    static func copyName(_ slot: Int) -> String {
        "trips.v1.unread-\(slot).json"
    }

    func read() -> Found {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        guard let saved = TripFile.saved(at: url) else { return .unread }
        return .saved(saved)
    }

    static func saved(at url: URL) -> TripSaved? {
        (try? Data(contentsOf: url)).flatMap { TripSaved($0) }
    }

    func write(_ saved: TripSaved) throws {
        guard let text = saved.text else { throw CocoaError(.coderInvalidValue) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url, options: .atomic)
    }

    // MARK: 讀不懂的原檔

    private var places: [URL] {
        TripFile.slots.map { folder.appendingPathComponent(TripFile.copyName($0)) }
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
