import SwiftUI
import VeggieKit

/// 設定頁的「一般」那一區：外觀、到點通知、觸覺回饋、產品更新、聲音（音量軸）。
/// 外觀與觸覺回饋是這支手機的偏好，存在 UserDefaults，不進備份檔。
/// 主題 12-13 晚上搬到「成就」下面那張卡（SettingsThemeCard），這裡不再有一列，免得兩個入口。
struct SettingsGeneral: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Appearance.storageKey) private var appearanceCode = Appearance.system.rawValue
    @AppStorage(VeggieHaptics.storageKey) private var hapticsOn = true

    private var appearance: Appearance {
        Appearance(rawValue: appearanceCode) ?? .system
    }

    var body: some View {
        SettingsSection(title: VeggieText.general) {
            appearanceRow
            SettingsDivider()
            notificationRow
            SettingsToggle(
                icon: "iphone.radiowaves.left.and.right",
                label: VeggieText.haptics,
                isOn: hapticsOn
            ) { isOn in
                hapticsOn = isOn
            }
            SettingsDivider()
            // 有新版本要不要提醒（UpdateNotice 模組）
            SettingsUpdates()
            SettingsDivider()
            soundRow
        }
    }

    /// 聲音：按開始番茄落桌的咚、到點通知的聲音。以前是開關，現在是音量軸，拉到最左＝關。
    /// 放手時啵一聲給人聽聽看多大。到點通知是系統的聲音，大小跟手機音量走，這裡只管響不響。
    private var soundRow: some View {
        let volume = model.state.settings.soundVolume
        return VStack(spacing: .zero) {
            SettingsRow(
                icon: volume > 0 ? "speaker.wave.2" : "speaker.slash",
                label: Words.soundRow,
                value: Words.volumeValue(volume)
            )
            VolumeSlider(value: volume, a11yLabel: Words.soundVolumeA11y) { next in
                model.update { $0.soundVolume = next }
                FeelSounds.shared.sample(volume: next)
            }
            .padding(.bottom, Tokens.Space.s)
        }
    }

    /// 外觀三選一，選完立刻換。聚焦模式的黑底是固定的顏色，不跟著變。
    private var appearanceRow: some View {
        Menu {
            Picker(VeggieText.appearance, selection: $appearanceCode) {
                ForEach(Appearance.allCases) { option in
                    Text(option.title).tag(option.rawValue)
                }
            }
        } label: {
            PixelSettingsRow(
                label: VeggieText.appearance,
                value: appearance.title,
                tail: .push
            )
        }
        .buttonStyle(.plain)
        .onChange(of: appearanceCode) { appearance.apply() }
    }

    /// 到點通知：允許「開著」；被拒「沒開」＋點了去系統設定；
    /// 還沒問過整列不出現（第一次按開始才問，那時系統設定裡也還沒有這一列）。
    @ViewBuilder private var notificationRow: some View {
        switch model.notif {
        case .undetermined:
            EmptyView()
        case .granted:
            SettingsRow(icon: "bell", label: Words.notifRow, value: Words.notifOn)
            SettingsDivider()
        case .denied:
            SettingsRow(
                icon: "bell",
                label: Words.notifRow,
                value: Words.notifOff,
                accessory: .external
            ) {
                SystemSettings.openNotifications()
            }
            SettingsDivider()
        }
    }
}
