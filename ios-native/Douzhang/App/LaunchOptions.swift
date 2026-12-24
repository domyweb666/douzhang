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
        case "settings", "settings-data", "full", "theme", "rhythm", "support": .settings
        case "pixel-sample": .settings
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

    /// 打開就從設定頁開像素樣本頁（介面改版 DD1 那一頁）。只開畫面
    static var opensPixelSample: Bool {
        value("DOUZHANG_PAGE") == "pixel-sample"
    }

    /// 打開就推進番茄工作法那頁（設定→番茄工作法）。只開畫面，不換設定
    static var opensRhythm: Bool {
        value("DOUZHANG_PAGE") == "rhythm"
    }

    /// 打開就推進支援對話的「我的回報」清單（設定→支援對話）。只開畫面：
    /// 還沒送過訊息時那一頁不連網，是空的清單
    static var opensSupport: Bool {
        value("DOUZHANG_PAGE") == "support"
    }

    /// 有指定部落的哪一個畫面（下面幾種）：待機直接在首頁的部落開，休息先開整頁部落再開裡面的。
    /// 只開畫面，不蓋東西、不動開關
    static var tribeShot: Bool {
        value("DOUZHANG_PAGE").hasPrefix("tribe-")
    }

    /// 一打開就開日記半頁（待機左上的時代鈕、整頁部落右上的日記）
    static var tribeDiary: Bool {
        value("DOUZHANG_PAGE") == "tribe-diary"
    }

    /// "tribe-plot-7" → 7：一打開就開那塊地的半頁
    static var tribePlot: Int? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-plot-"
        return page.hasPrefix(head) ? Int(page.dropFirst(head.count)) : nil
    }

    /// "tribe-worship"：村民定格在舉手那一格（朝 make_state 擺好的第一樣蓋好的東西）
    static var tribeWorship: Bool {
        value("DOUZHANG_PAGE") == "tribe-worship"
    }

    /// "tribe-cover"：待機也開整頁部落（平常只有休息那張卡打得開）
    static var tribeCover: Bool {
        value("DOUZHANG_PAGE") == "tribe-cover"
    }

    /// "tribe-planting"：進選地模式（挑第一棟會蓋、地上還沒有的）。休息時照真的那條路：樹頁收好才開整頁部落
    static var tribePlanting: Bool {
        value("DOUZHANG_PAGE") == "tribe-planting"
    }

    /// "tribe-swap"：整頁部落一打開就開換物資半頁（要學會以物易物才有）
    static var tribeSwap: Bool {
        value("DOUZHANG_PAGE") == "tribe-swap"
    }

    /// 樹頁的截圖走查停在哪裡。跟用手點同一條路
    enum TreePage: String {
        /// 停在上次看的那一頁（第一次是現在選著的標籤）、「合」那一頁、選一顆還差幾份的
        case plain = "tree"
        case join = "tree-join"
        case short = "tree-short"

        /// 樹頁要停在哪一顆；nil 就照樹頁自己的預設
        func key(in shot: TreeShot?) -> TreeKey? {
            switch self {
            case .plain:
                return nil
            case .join:
                return .join(.plow)
            case .short:
                let cells = shot?.lines.flatMap { $0.trunk + $0.tech + $0.rite } ?? []
                return cells.first { $0.state == .open && $0.need > 0 }.map { .node($0.node) }
            }
        }
    }

    static var treePage: TreePage? {
        TreePage(rawValue: value("DOUZHANG_PAGE"))
    }

    /// 出門的截圖走查停在哪裡（"trip-" 開頭的頁名）。跟用手點同一條路
    enum TripShot: String {
        /// 村民來問的半頁、東西那頁、從那頁湊、看整張
        case ask, things, whole
        case thingsMix = "things-mix"
        /// 待機：替他點亮著的那格、點一格配得上手上東西的動靜（會寫進走查用的存檔）
        case lit, match
        /// 休息：見聞卡看到第二格、收掉後的提問卡、替他選第二個看得到什麼
        case restSecond = "rest-second"
        case restAsk = "rest-ask"
        case restReply = "rest-reply"
        /// 休息：湊東西、照提示湊成、挑兩樣湊不成（後兩個與 reply 會寫進走查用的存檔）
        case restMix = "rest-mix"
        case restMade = "rest-made"
        case restFlop = "rest-flop"

        /// 要先把見聞卡收掉的那幾種
        var isRest: Bool {
            switch self {
            case .restAsk, .restReply, .restMix, .restMade, .restFlop: true
            case .ask, .things, .thingsMix, .whole, .lit, .match, .restSecond: false
            }
        }
    }

    static var tripShot: TripShot? {
        let page = value("DOUZHANG_PAGE")
        let head = "trip-"
        return page.hasPrefix(head) ? TripShot(rawValue: String(page.dropFirst(head.count))) : nil
    }

    /// 設定頁一打開就捲到「資料」那區（匯出、匯入、清除；上架截圖用）。只捲畫面，不碰資料與買了沒
    static var opensData: Bool {
        value("DOUZHANG_PAGE") == "settings-data"
    }

    /// 有指定存檔資料夾（截圖走查）或正在跑單元測試：畫面要每次都一樣，不查 App Store 有沒有新版本
    static var isScripted: Bool {
        dataFolder != nil || !value("XCTestConfigurationFilePath").isEmpty
    }

    /// 一打開就擺出「有新版本」那張提示（只擺畫面，不記任何紀錄以外的東西）
    static var showsUpdateOffer: Bool {
        value("DOUZHANG_PAGE") == "update-offer"
    }

    /// 一打開就擺出更新後的「新功能」頁（新功能檔沒寫這一版就用示範文字）
    static var showsWhatsNew: Bool {
        value("DOUZHANG_PAGE") == "update-new"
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
