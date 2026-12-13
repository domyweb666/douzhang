import SwiftUI

/// 設定 → 番茄工作法 推進來的那一頁（12-13 多米：設定只留一列，點進去才是整段，像別的 app 的「選擇機械軸」）。
/// 內容就是原本攤在設定頁的那一段（SettingsRhythm），原封不動；短休息、長休息的半頁照舊由設定頁開（onOpen）。
/// 左上返回由系統畫；這一頁沒有自己的左右滑手勢，左右滑換頁在推進來時鎖住（PagerMotion.pushed）。
struct SettingsRhythmPage: View {
    var onOpen: (SettingsSheet) -> Void

    var body: some View {
        ScrollView {
            SettingsRhythm(onOpen: onOpen)
                .padding(.top, Tokens.Layout.section)
                .padding(.bottom, Tokens.Layout.bottomClear)
        }
        .scrollIndicators(.hidden)
        // NavigationStack 自己會鋪系統底色，這裡鋪回畫布色（跟著主題）；捲動時導覽列也是畫布色，不出現一塊毛玻璃
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle(Words.rhythm)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Tokens.Colors.background, for: .navigationBar)
        // 返回鍵跟設定頁其他可點的字同色
        .tint(Tokens.Colors.accentText)
    }
}
