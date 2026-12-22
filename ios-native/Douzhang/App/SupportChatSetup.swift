import SwiftUI
import VeggieKit

/// 番茄帳接上支援對話（Douzhang/SupportChat/）的地方：app 代號、官網網址、番茄帳的顏色和字型。
/// 支援對話那一包不碰番茄帳的型別，番茄帳的值都從這裡傳進去。
/// app 代號沿用 VeggieConfig 的 fanqiezhang（官網 SUPPORT_APPS 白名單要有這一個）。
enum SupportChatSetup {
    /// 網址寫錯時是 nil，設定頁就不出現那一列。
    /// appName 是 app 顯示名：支援對話那一包目前沒有哪裡用到它（不顯示、也不送給官網），
    /// 送出去認 app 的是 appSlug。跟著 Words.appName，之後那一包開始用它時名字才是對的。
    static let config = URL(string: "https://domyweb.org").map {
        SupportChatConfig(
            appSlug: VeggieConfig.douzhang.slug,
            baseURL: $0,
            appName: Words.appName
        )
    }

    /// 每次讀都重新拿顏色：換主題後支援對話跟著換（Tokens.Colors 跟著 ThemeState）
    static var style: SupportChatStyle {
        SupportChatStyle(
            canvas: Tokens.Colors.background,
            surface: Tokens.Colors.card,
            surfaceMuted: Tokens.Colors.fillButton,
            separator: Tokens.Colors.separator,
            fieldBorder: Tokens.Colors.fieldBorder,
            accent: Tokens.Colors.accent,
            onAccent: Tokens.Colors.onAccent,
            textPrimary: Tokens.Colors.textPrimary,
            textSecondary: Tokens.Colors.textSecondary,
            textDisabled: Tokens.Colors.disabledText,
            destructive: Tokens.Colors.danger,
            titleFont: Tokens.Fonts.section,
            bodyFont: Tokens.Fonts.body,
            footnoteFont: Tokens.Fonts.caption
        )
    }

    /// 設定頁那一列讀的未讀數
    static let unreadKey = SupportChatUnread.storageKey(appSlug: VeggieConfig.douzhang.slug)

    /// App 打開、回到前景時問一次有沒有新回覆；還沒送過訊息就不連網，失敗就算了
    @MainActor
    static func refreshUnread() async {
        guard let config else {
            return
        }
        await SupportChatUnread.refresh(config: config)
    }
}

/// 設定 → 支援對話 推進來的「我的回報」清單頁。
/// 跟番茄工作法那頁一樣：鋪畫布色、導覽列不出現毛玻璃、返回鍵用可點的字色。
/// 推進來時左右滑換頁鎖住（PagerMotion.supportOpen），左緣滑回只剩返回。
struct SupportChatPage: View {
    let config: SupportChatConfig

    var body: some View {
        SupportChatListView(config: config, style: SupportChatSetup.style)
            .background(Tokens.Colors.background.ignoresSafeArea())
            .toolbarBackground(Tokens.Colors.background, for: .navigationBar)
            .tint(Tokens.Colors.accentText)
    }
}
