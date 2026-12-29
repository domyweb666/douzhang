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
/// 3. 舊版本的留著：不會再跳出來，但設定裡的「新功能」會一版一版列出來，全新安裝的人也看得到。
enum WhatsNewNotes {
    static let byVersion: [String: [String]] = [
        "1.1.0": [
            "首頁變成一個部落。專注的每一分鐘換成物資，選一塊地，蓋你想蓋的",
            "右上多了科技樹。先在樹上學會蓋法再蓋，房子蓋好，旁邊開出一個技術、一個祭典",
            "專注 10 分鐘以上，村民會扛回一包，分 C、B、A、S，越往上多帶越多。以前的紀錄也補算了",
            "完整版多了三樣：週報月報、匯出表格、寫進行事曆",
        ],
    ]

    /// 設定裡「新功能」那一頁：寫過的版本全部列出來，新的在上。版本號看不懂或沒有字的不列。
    static func history(in notes: [String: [String]] = byVersion) -> [WhatsNewPage] {
        notes.keys
            .filter { VersionCompare.parts($0) != nil }
            .sorted { VersionCompare.isNewer($0, than: $1) }
            .map { WhatsNewPage(version: $0, lines: lines(for: $0, in: notes)) }
            .filter { !$0.lines.isEmpty }
    }

    /// 這一版要顯示的那幾條。1.1 與 1.1.0 算同一版；沒寫或都是空白就回空的。
    static func lines(for version: String, in notes: [String: [String]] = byVersion) -> [String] {
        let match = notes.first { VersionCompare.isSame($0.key, version) }
        return (match?.value ?? []).filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
