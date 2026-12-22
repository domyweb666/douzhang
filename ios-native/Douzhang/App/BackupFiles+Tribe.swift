import Foundation

extension BackupFiles {
    /// 匯入檔裡部落的擺法。跟 readImport 分開讀：那邊只管番茄，簽名與行為都不動。
    /// 檔太大、讀不到、沒有那一欄、讀不懂都是 nil（現有的擺法留著）。
    static func readTribe(_ url: URL) -> [Int: TribePlot]? {
        // 從檔案選取器來的檔要先借權限才讀得到；自己資料夾裡的檔借不到也沒關係
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= Params.importMaxBytes,
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return BackupTribe.plots(in: text)
    }
}
