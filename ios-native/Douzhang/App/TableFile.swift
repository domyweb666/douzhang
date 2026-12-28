import Foundation

/// 匯出表格的暫存檔。放哪裡、分享完怎麼刪跟備份的匯出同一套（BackupFiles.writeExport）。
enum TableFile {
    /// 寫到那個資料夾，回那個檔。寫不成回 nil。
    static func write(_ state: AppState, now: Millis, into folder: URL) -> URL? {
        let url = folder.appendingPathComponent(Words.tableFile(Store.dayKey(now)))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(TableRule.text(state).utf8).write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
