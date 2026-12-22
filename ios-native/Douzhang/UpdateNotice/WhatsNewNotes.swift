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
    static let byVersion: [String: [String]] = [
        "1.1.0": [
            "首頁變成一個部落。專注的每一分鐘換成物資，選一塊地，蓋你想蓋的",
            "專注滿 200 小時進鐵器時代，滿 500 小時進城邦時代，每進一個時代多開一排地",
            "每個標籤多了兩棟大房子可以蓋，像鐵匠鋪、圖書館",
            "設定裡多了支援對話，哪裡怪可以直接寫給我，我會在同一頁回你",
        ],
    ]

    /// 這一版要顯示的那幾條。1.1 與 1.1.0 算同一版；沒寫或都是空白就回空的。
    static func lines(for version: String, in notes: [String: [String]] = byVersion) -> [String] {
        let match = notes.first { VersionCompare.isSame($0.key, version) }
        return (match?.value ?? []).filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
