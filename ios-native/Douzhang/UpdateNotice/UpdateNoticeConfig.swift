import SwiftUI

/// 更新提示模組對外唯一的設定。整個 UpdateNotice 資料夾不認得這個 app 的任何型別：
/// 要搬到別的 app，複製資料夾、換這三個值、照 README 接三個進入點就好。
struct UpdateNoticeConfig {
    /// 拿去問 App Store 的那個 app
    var bundleId: String
    /// 哪一區的 App Store（tw）
    var country: String
    /// 存在 UserDefaults 的鍵都加這個前綴，免得跟 app 自己的撞名
    var keyPrefix: String
    /// 提示內文裡的 app 名字（「部落出門了 1.3.0 可以更新了」）
    var appName: String

    /// 現在跑的這一版（CFBundleShortVersionString）。讀不到就是空字串，後面一律當比不了、不提示
    static var runningVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// Debug 版與 TestFlight 版才有測試開關；App Store 下載的正式版一律 false。
    /// TestFlight 用收據檔名判斷（sandboxReceipt）：不用多拉 StoreKit，也不連網。
    static var showsTestTools: Bool {
        #if DEBUG
            return true
        #else
            return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }
}

/// 畫面要用的顏色、字、間距、動畫，全部從外面給：模組裡不寫死任何樣式，跟著 app 現有的樣子走。
struct UpdateNoticeStyle {
    var textPrimary: Color
    var textSecondary: Color
    var accent: Color
    var onAccent: Color
    var surface: Color
    var fill: Color
    /// 提示卡後面那層暗幕
    var scrim: Color

    var title: Font
    var body: Font
    var button: Font

    /// 卡片與整頁的內距
    var pad: CGFloat
    /// 一組東西之間的距離
    var gap: CGFloat
    /// 一條一條之間的距離
    var itemGap: CGFloat
    var radius: CGFloat
    var buttonHeight: CGFloat
    /// 手指按得到的最小邊長（右上的關閉鈕）
    var tapMin: CGFloat
    /// 按下去變淡多少
    var pressedOpacity: Double
    /// 卡片滑上來的動畫；開了「減少動態效果」就不用
    var motion: Animation
}

/// 畫面上的字。預設是繁體中文，要換說法或換語言在建立時蓋掉。
struct UpdateNoticeText {
    var offerTitle = "有新版本"
    var goToStore = "前往 App Store"
    var later = "之後再說"
    var close = "關閉"
    var whatsNewTitle = "新功能"
    var gotIt = "知道了"
    var toggleRow = "產品更新"
    var testSection = "更新提示測試"
    var simulateOffer = "模擬有新版本"
    var simulateUpdated = "模擬剛更新完"
    var clearRecords = "清除更新提示紀錄"
    /// 「模擬剛更新完」而新功能檔沒寫這一版時，用這段示範文字
    var sampleNotes = ["這是示範文字：新功能檔還沒寫這一版", "寫了之後，這裡會換成那一版的內容"]

    func offerBody(appName: String, version: String) -> String {
        "\(appName) \(version) 可以更新了"
    }

    func versionLine(_ version: String) -> String {
        "版本 \(version)"
    }
}
