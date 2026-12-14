import SwiftUI

/// 設定頁的「番茄工作法」那一區（12-13 前叫「節奏」；同一天照比較稿 B 版改成 iPhone 設定清單）：
/// 三種休息各一列（名字＋一句白話），選中的右邊打勾；下面「休息怎麼算」長出跟它有關的列：
/// 照我設的＝短休息、長休息、自動開始；智能計時自己算長短，只剩自動開始；不計時沒有長度，整塊收起來。
/// 最下面一行照現在的設定講休息怎麼算。存的值、三種的行為都跟以前一樣，只換樣子。
/// 12-13 晚上起這一段整個搬進「設定 → 番茄工作法」推進去的那頁（SettingsRhythmPage），設定頁只留一列。
struct SettingsRhythm: View {
    @Environment(AppModel.self) private var model
    var onOpen: (SettingsSheet) -> Void

    private let modes: [RestMode] = [.auto, .smart, .own]

    var body: some View {
        let settings = model.state.settings
        let footer = Words.restFooter(settings)
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            // 最上面一張示意圖：三種休息差在哪，跟著選的那種與現在的設定換（12-15 比較稿 B 番茄串）
            RhythmPreview(
                settings: settings,
                len: Machine.typeOf(model.state, settings.typeId).len
            )
            .padding(.bottom, Tokens.Layout.group)
            // 卡片上面不放「番茄工作法」：推進來那頁的導覽列標題已經是它（12-13 晚上 M 第 4 件）
            SettingsSection(footer: settings.restMode == .own ? footer : nil) {
                ForEach(modes, id: \.self) { mode in
                    if mode != modes.first {
                        SettingsDivider()
                    }
                    modeRow(mode, isOn: mode == settings.restMode)
                }
            }
            if settings.restMode != .own {
                Text(Words.restRow)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .padding(.horizontal, Tokens.Layout.cardPad)
                    .padding(.top, Tokens.Layout.group)
                    .accessibilityAddTraits(.isHeader)
                SettingsSection(footer: footer) { restRows(settings) }
            }
        }
        .haptic(.selection, trigger: settings.restMode)
    }

    /// 一種休息：上面名字（選中的加粗）、下面一句白話，選中的右邊打勾。讀屏念「已選取」。
    private func modeRow(_ mode: RestMode, isOn: Bool) -> some View {
        Button {
            guard !isOn else { return }
            Feel.change { model.update { $0.restMode = mode } }
        } label: {
            HStack(spacing: Tokens.Layout.group) {
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(Words.restModeTitle(mode))
                        .font(isOn ? Tokens.Fonts.bodyStrong : Tokens.Fonts.body)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(Words.restModeLine(mode))
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if isOn {
                    Image(systemName: "checkmark")
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.accentText)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Tokens.Layout.rowPadV)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// 「休息怎麼算」那張卡：照我設的有短休息、長休息；不計時以外都有自動開始。
    @ViewBuilder
    private func restRows(_ settings: AppSettings) -> some View {
        if settings.restMode == .auto {
            SettingsRow(
                icon: "timer",
                label: Words.restShortRow,
                value: RestWords.short(settings.restShort)
            ) {
                onOpen(.restShort)
            }
            SettingsDivider()
            SettingsRow(
                icon: "bed.double",
                label: Words.restLongRow,
                value: RestWords.long(settings)
            ) {
                onOpen(.restLong)
            }
            SettingsDivider()
        }
        SettingsToggle(
            icon: "forward.end",
            label: Words.autoNextRow,
            isOn: settings.autoNext
        ) { isOn in
            model.update { $0.autoNext = isOn }
        }
    }
}

/// 休息那幾列右邊的值怎麼寫。
enum RestWords {
    static func short(_ value: RestShort) -> String {
        switch value {
        case .auto: Words.restShortAuto
        case let .minutes(fixed): Words.minutes(fixed)
        }
    }

    static func long(_ settings: AppSettings) -> String {
        settings.restLongEvery > 0
            ? Words.restLongValue(settings.restLongEvery, settings.restLongMinutes)
            : Words.restLongOff
    }

    static func every(_ count: Int) -> String {
        count > 0 ? Words.restLongEvery(count) : Words.restLongOff
    }
}

/// 短休息半頁：滾輪選「跟著長度」或固定幾分。
struct RestShortSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let selection = Binding(
            get: { model.state.settings.restShort },
            set: { model.setRestShort($0) }
        )
        SheetCard(title: Words.restShortRow) {
            Picker(Words.restShortRow, selection: selection) {
                ForEach(Params.restShortOptions, id: \.self) { option in
                    Text(RestWords.short(option)).tag(option)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            BigButton(label: Words.confirm) { dismiss() }
        }
    }
}

/// 長休息半頁：左邊每幾顆（含「關」）、右邊幾分，兩個滾輪並排。
struct RestLongSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let every = Binding(
            get: { model.state.settings.restLongEvery },
            set: { model.setRestLongEvery($0) }
        )
        let minutes = Binding(
            get: { model.state.settings.restLongMinutes },
            set: { model.setRestLongMinutes($0) }
        )
        SheetCard(title: Words.restLongRow) {
            HStack(spacing: .zero) {
                Picker(Words.restLongRow, selection: every) {
                    ForEach(Params.restLongEveryOptions, id: \.self) { count in
                        Text(RestWords.every(count)).tag(count)
                    }
                }
                Picker(Words.restLongRow, selection: minutes) {
                    ForEach(Params.restLongMinuteOptions, id: \.self) { count in
                        Text(Words.minutes(count)).tag(count)
                    }
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            BigButton(label: Words.confirm) { dismiss() }
        }
    }
}
