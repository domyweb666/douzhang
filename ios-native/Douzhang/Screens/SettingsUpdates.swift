import SwiftUI

/// 設定頁「一般」裡的一列：產品更新（鈴鐺＋開關）。預設開；關掉就不查 App Store、不跳「有新版本」。
/// 「新功能」頁不受這個開關影響（它不連網）。
struct SettingsUpdates: View {
    @Environment(UpdateNoticeCenter.self) private var center

    var body: some View {
        SettingsToggle(
            icon: "bell.badge",
            label: center.text.toggleRow,
            isOn: center.isEnabled
        ) { isOn in
            center.setEnabled(isOn)
        }
    }
}

/// 更新提示的測試開關：只在 Debug 與 TestFlight 版出現，App Store 下載的正式版整區不畫。
struct SettingsUpdateTests: View {
    @Environment(UpdateNoticeCenter.self) private var center

    var body: some View {
        if UpdateNoticeConfig.showsTestTools {
            let text = center.text
            SettingsSection(title: text.testSection) {
                row("arrow.down.app", text.simulateOffer) {
                    Task { await center.simulateOffer() }
                }
                SettingsDivider()
                row("sparkles", text.simulateUpdated) { center.simulateUpdated() }
                SettingsDivider()
                row("eraser", text.clearRecords) { center.clearRecords() }
            }
        }
    }

    private func row(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        SettingsRow(icon: icon, label: label, accessory: .none, action: action)
    }
}
