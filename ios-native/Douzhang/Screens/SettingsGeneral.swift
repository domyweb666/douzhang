import SwiftUI
import VeggieKit

/// 設定頁的「一般」那一區：外觀、主題、到點通知、觸覺回饋、聲音（音量軸）。
/// 外觀、主題與觸覺回饋是這支手機的偏好，存在 UserDefaults，不進備份檔。
struct SettingsGeneral: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Appearance.storageKey) private var appearanceCode = Appearance.system.rawValue
    @AppStorage(VeggieHaptics.storageKey) private var hapticsOn = true
    @State private var themeOpen = false

    private var appearance: Appearance {
        Appearance(rawValue: appearanceCode) ?? .system
    }

    var body: some View {
        SettingsSection(title: VeggieText.general) {
            appearanceRow
            SettingsDivider()
            SettingsRow(
                icon: "paintpalette",
                label: Words.theme,
                value: ThemeState.shared.palette.name
            ) {
                themeOpen = true
            }
            SettingsDivider()
            notificationRow
            VeggieToggleRow(
                icon: "iphone.radiowaves.left.and.right",
                title: VeggieText.haptics,
                isOn: $hapticsOn
            )
            SettingsDivider()
            soundRow
        }
        .sheet(isPresented: $themeOpen) {
            ThemeScreen()
        }
        .task { await openThemeForShot() }
    }

    /// 開發版截圖走查：排版好了再開，跟點那一列同一條路。
    private func openThemeForShot() async {
        guard LaunchOptions.opensTheme else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        themeOpen = true
    }

    /// 聲音：番茄掉進堆裡的啵、碰撞的嗒、到點通知的聲音。以前是開關，現在是音量軸，拉到最左＝關。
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
                JarSounds.shared.sample(volume: next)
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
            VeggieRow(
                icon: "circle.lefthalf.filled",
                title: VeggieText.appearance,
                value: appearance.title,
                accessory: .push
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
