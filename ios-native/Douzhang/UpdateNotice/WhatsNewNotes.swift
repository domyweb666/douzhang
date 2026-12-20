import Foundation

/// 「新功能」頁的文字，全部集中在這個檔，依版本號對應。
///
/// 每次發版怎麼加：
/// 1. 在下面的 byVersion 加一筆，鍵是這次的版本號（跟 project.yml 的 MARKETING_VERSION 一樣），
///    值是幾條短句，一條講一件使用者看得到的事。例如：
///        "1.1.0": [
///            "設定裡多了支援對話，可以直接跟我們說話",
///            "有新版本時會提醒你",
///        ],
/// 2. 這一版沒寫、或寫成空的，更新後就不會跳「新功能」頁。
/// 3. 舊版本的可以留著，不會再顯示；全新安裝的人也不會看到。
enum WhatsNewNotes {
    static let byVersion: [String: [String]] = [:]

    /// 這一版要顯示的那幾條。1.1 與 1.1.0 算同一版；沒寫或都是空白就回空的。
    static func lines(for version: String, in notes: [String: [String]] = byVersion) -> [String] {
        let match = notes.first { VersionCompare.isSame($0.key, version) }
        return (match?.value ?? []).filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
