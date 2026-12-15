import Foundation

/// 開發版的啟動選項：給雲端模擬器截圖走查用（scripts/screens.sh）。
/// 用環境變數指定讀哪個資料夾的存檔、一開始停在哪一頁、番茄架看哪一種。正式 build 一律讀不到。
enum LaunchOptions {
    private static func value(_ name: String) -> String {
        #if DEBUG
            return ProcessInfo.processInfo.environment[name] ?? ""
        #else
            return ""
        #endif
    }

    /// 存檔改放這個資料夾（裡面先擺好要截的那一態）。沒指定是 nil。
    static var dataFolder: URL? {
        let path = value("DOUZHANG_DATA_DIR")
        return path.isEmpty ? nil : URL(fileURLWithPath: path)
    }

    static var page: Page {
        switch value("DOUZHANG_PAGE") {
        case "rack": .rack
        case "settings", "settings-data", "full", "theme", "rhythm": .settings
        default: .home
        }
    }

    /// 打開就停在付費頁。只開畫面，不碰買了沒。
    static var opensFull: Bool {
        value("DOUZHANG_PAGE") == "full"
    }

    /// 打開就停在主題頁（設定→主題卡上面那一列）。只開畫面，不換主題
    static var opensTheme: Bool {
        value("DOUZHANG_PAGE") == "theme"
    }

    /// 打開就推進番茄工作法那頁（設定→番茄工作法）。只開畫面，不換設定
    static var opensRhythm: Bool {
        value("DOUZHANG_PAGE") == "rhythm"
    }

    /// 設定頁一打開就捲到「資料」那區（匯出、匯入、清除；上架截圖用）。只捲畫面，不碰資料與買了沒
    static var opensData: Bool {
        value("DOUZHANG_PAGE") == "settings-data"
    }

    static var rackMode: RackMode {
        ["stats", "stats-end"].contains(value("DOUZHANG_RACK")) ? .stats : .calendar
    }

    /// 分析一打開就捲到最下面（看「這兩週記了什麼」那張，截圖走查用）
    static var statsEnd: Bool {
        value("DOUZHANG_RACK") == "stats-end"
    }

    /// 番茄架一打開看哪一種。沒指定（正式 build 一律）是月：12-13 照抄蒜日子，月是主版
    static var rackView: RackView {
        switch value("DOUZHANG_RACK") {
        case "day": .day
        case "three": .three
        case "week": .week
        default: .month
        }
    }

    /// 一打開番茄架就拉開左上的選單（截圖走查用）
    static var rackMenu: Bool {
        value("DOUZHANG_RACK") == "menu"
    }
}
