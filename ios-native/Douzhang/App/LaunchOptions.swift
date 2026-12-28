import Foundation

/// 開發版的啟動選項：給雲端模擬器截圖走查用（scripts/screens.sh）。
/// 用環境變數指定讀哪個資料夾的存檔、一開始停在哪一頁、番茄架看哪一種。正式 build 一律讀不到。
enum LaunchOptions {
    static func value(_ name: String) -> String {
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

    /// 一開始停在哪一層（GG1）："rack" 是地窖的日記，DOUZHANG_RACK 指定分析時是倉庫；
    /// 原本開設定的那幾種都是行囊
    static var page: Page {
        switch value("DOUZHANG_PAGE") {
        case "rack": rackMode == .stats ? .store : .diary
        case "settings", "settings-data", "full", "theme", "rhythm", "support": .pack
        case "pixel-sample", "widget-sample", "live-sample": .pack
        case "achievements": .diary
        case let name where name.hasPrefix(sackSample): .pack
        case "weekly": .store
        default: .home
        }
    }

    /// "sack-sample-A-end" → "A-end"：從設定頁開開包的樣本頁，定格在那一刻（SackSampleShot）
    static let sackSample = "sack-sample-"

    /// 首頁一打開就開哪一張（"home-" 開頭的頁名）。跟用手點同一條路，只開畫面
    enum HomeShot: String {
        /// 待機與計時中都有的：背景音、在做什麼
        case sound, doing
        /// 待機：選標籤的半頁、點大時間開的整頁刻度尺
        case tag, dial
        /// 計時中：記一筆、結束這趟、作廢的原因
        case note, end
        case voidReason = "void"
    }

    static var homeShot: HomeShot? {
        let page = value("DOUZHANG_PAGE")
        let head = "home-"
        return page.hasPrefix(head) ? HomeShot(rawValue: String(page.dropFirst(head.count))) : nil
    }

    /// "cellar-40"、"-85"、"-crumbs"：下地窖定格在走到四成、八成五、停下來正在掉土（倉庫那一頁）
    static var cellarMoment: StrataMoment? {
        let page = value("DOUZHANG_PAGE")
        let head = "cellar-"
        guard page.hasPrefix(head) else { return nil }
        return StrataMoment(rawValue: String(page.dropFirst(head.count)))
    }

    /// 打開就從日記開「所有成就」那張半頁（日記最上面的貼紙）。只開畫面
    static var opensAchievements: Bool {
        value("DOUZHANG_PAGE") == "achievements"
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

    /// 打開就從設定頁開像素樣本頁，停在最下面小工具那一區。只開畫面
    static var opensWidgetSample: Bool {
        value("DOUZHANG_PAGE") == "widget-sample"
    }

    /// 打開就從設定頁開像素樣本頁，停在鎖定畫面那張卡那一區（它下面的小工具那一區不畫，它才在最下面）。
    /// 只開畫面
    static var opensLiveSample: Bool {
        value("DOUZHANG_PAGE") == "live-sample"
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

    /// 有指定部落的哪一個畫面（下面幾種）：待機直接在首頁的部落開，休息先開整頁部落再開裡面的
    /// （只收過一趟、地上還沒動過的休息例外，直接在休息那頁開）。
    /// 只開畫面，不蓋東西、不動開關
    static var tribeShot: Bool {
        value("DOUZHANG_PAGE").hasPrefix("tribe-")
    }

    /// 一打開就進地窖的日記（跟點左上的時代牌子同一條路）。待機與休息都是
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

    /// "tribe-kneel-chips"、"-turn"、"-land"、"-down"、"-store"：收下祭拜定格在那一刻（+N 剛碎開、
    /// 換頁換到一半：太陽升到一半、物資條滑到一半、物資剛落地、第一拜額頭貼地、起身物資跳進地窖）。
    /// 待機與休息都直接在首頁演，不開整頁部落
    static var tribeKneel: PixelKneelMoment? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-kneel-"
        guard page.hasPrefix(head) else { return nil }
        return PixelKneelMoment(rawValue: String(page.dropFirst(head.count)))
    }

    /// "tribe-sack-A-end" → "A-end"：首頁真的那一趟開包定格在那一刻（字同 SackSampleShot）。
    /// 等級從紀錄算，跟寫的不一樣就不擺（make_state.py 的 sack-*）
    static var tribeSack: SackSampleShot? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-sack-"
        return page.hasPrefix(head) ? SackSampleShot(String(page.dropFirst(head.count))) : nil
    }

    /// "tribe-air-30.4"：雲與樹定格在第 30.4 秒的樣子（PixelBreeze）。待機在首頁，休息在整頁部落。
    /// "tribe-sunup-fade" 的雲固定飄開幾格，看是不是從那裡淡掉
    static var tribeAir: Double? {
        if tribeSunup == .fade {
            return 24
        }
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-air-"
        return page.hasPrefix(head) ? Double(page.dropFirst(head.count)) : nil
    }

    /// "tribe-show-glow"、"-lamps"、"-fire"、"-sky"：點過的祭典只畫這幾種，一種一種看得清楚
    static func shows(_ all: [TreeShow: [String]]) -> [TreeShow: [String]] {
        let picks: [TreeShow]
        switch value("DOUZHANG_PAGE") {
        case "tribe-show-glow": picks = [.glow]
        case "tribe-show-lamps": picks = [.lanterns]
        case "tribe-show-fire": picks = [.bonfire, .sparks, .fireflies]
        case "tribe-show-sky": picks = [.aurora, .rainbow, .kite, .stars]
        default: return all
        }
        return all.filter { picks.contains($0.key) }
    }

    /// "tribe-sunup-fade"、"-fall"、"-rise"：計時中那一頁定格在按開始的那一刻
    /// （雲淡到一半、太陽快沉完、從左邊升起來）
    static var tribeSunup: PixelSunupMoment? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-sunup-"
        guard page.hasPrefix(head) else { return nil }
        return PixelSunupMoment(rawValue: String(page.dropFirst(head.count)))
    }

    /// "tribe-raise-stack"、"-flash"、"-hop"：蓋房子定格在那一刻（疊到一半、蓋好閃一下、村民跳起來）。
    /// 待機在首頁，休息在整頁部落
    static var tribeRaise: PixelBuildMoment? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-raise-"
        guard page.hasPrefix(head) else { return nil }
        return PixelBuildMoment(rawValue: String(page.dropFirst(head.count)))
    }

    /// "tribe-cover"：待機也開整頁部落（平常只有休息那張卡打得開）
    static var tribeCover: Bool {
        value("DOUZHANG_PAGE") == "tribe-cover"
    }

    /// "tribe-planting"：進選地模式（挑第一棟會蓋、地上還沒有的）。休息時照真的那條路：樹頁收好才開整頁部落
    static var tribePlanting: Bool {
        value("DOUZHANG_PAGE") == "tribe-planting"
    }

    /// "tribe-swap"：整頁部落一打開就開換物資半頁（要學會以物易物才有）。
    /// "tribe-swap-ten"、"-most"：再選好給第一種，份數停在 10 份、最多
    static var tribeSwap: Bool {
        value("DOUZHANG_PAGE").hasPrefix("tribe-swap")
    }

    static var swapPicked: Bool {
        ["tribe-swap-ten", "tribe-swap-most"].contains(value("DOUZHANG_PAGE"))
    }

    static var swapMost: Bool {
        value("DOUZHANG_PAGE") == "tribe-swap-most"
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
        case "three": .three
        case "week": .week
        // "day" 與 "day-14" 這種
        case let rack where rack.hasPrefix("day"): .day
        default: .month
        }
    }

    /// "day-14" → 14：天檢視排在幾天前。「今天」那幾筆雲端在 UTC 清晨跑時會是空的，
    /// 要看固定內容就指定前面某一天（make_state 的 feed 排的日子不受現在幾點影響）
    private static var rackDayBack: Int? {
        let rack = value("DOUZHANG_RACK")
        let head = "day-"
        return rack.hasPrefix(head) ? Int(rack.dropFirst(head.count)) : nil
    }

    /// 日記一打開就捲到哪一天（跟從整個月點那一天回來同一條路）；空的＝停在最上面（沒指定、正式 build 一律）。
    /// 不再掛著的番茄架也讀它
    static var rackPicked: String {
        guard let back = rackDayBack else { return "" }
        return DayKeys.shift(Store.dayKey(TimeText.nowMillis()), days: -back)
    }

    /// 日記一打開就是「整個月」："month" 是這個月，"month-1" 是上個月。沒指定是 nil
    static var diaryMonth: String? {
        let rack = value("DOUZHANG_RACK")
        guard rack == "month" || rack.hasPrefix("month-") else { return nil }
        let back = Int(rack.dropFirst("month-".count)) ?? 0
        return DayKeys.shiftMonth(Store.dayKey(TimeText.nowMillis()), months: -back)
    }

    /// 月曆一打開就點開最近有收下的那一天，看當天面板（截圖走查用）
    static var rackPanel: Bool {
        value("DOUZHANG_RACK") == "panel"
    }

    /// 一打開番茄架就拉開左上的選單（截圖走查用）
    static var rackMenu: Bool {
        value("DOUZHANG_RACK") == "menu"
    }
}
