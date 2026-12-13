import SwiftUI
import VeggieKit

/// 主題頁（設定頁主題卡點「主題 ›」、或點要完整版的那幾套時開的整頁，照蒜日子的 ThemeSettingsScreen）：
/// 右上完成、大標、上面一塊固定的預覽，下面一張卡列七套，最下面是完整版的購買入口（設定頁同一塊）。
/// 點一套就換，整個 app 立刻跟著變；沒買的那幾套只試看，離開這一頁就換回原本那套。
struct ThemeScreen: View {
    @Environment(\.dismiss) private var dismiss

    private var theme: ThemeState {
        ThemeState.shared
    }

    var body: some View {
        VStack(spacing: .zero) {
            // 這一段不跟著捲：點列表最下面那幾套時，也要看得到預覽換色
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                HStack {
                    Spacer()
                    TextButton(label: Words.themeDone, flush: true) { dismiss() }
                }
                Text(Words.theme)
                    .font(Tokens.Fonts.largeTitle)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ThemePreview()
            }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.top, Tokens.Layout.item)
            .padding(.bottom, Tokens.Layout.group)
            list
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .veggieStyle(.douzhang)
        .haptic(.selection, trigger: theme.palette.id)
        // 試看只在這一頁有效，離開就換回去
        .onDisappear { theme.endPreview() }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                SettingsSection(footer: tryingLine) {
                    ForEach(ThemePalette.all, id: \.id) { palette in
                        if palette.id != ThemePalette.all.first?.id {
                            SettingsDivider()
                        }
                        ThemeRow(
                            palette: palette,
                            isOn: palette.id == theme.palette.id,
                            isLocked: !ThemeRule.canApply(palette.id, status: theme.status)
                        ) {
                            theme.pick(palette.id)
                        }
                    }
                }
                SettingsPurchase()
            }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.top, Tokens.Layout.item)
            .padding(.bottom, Tokens.Layout.footerTop)
        }
        .scrollIndicators(.hidden)
    }

    /// 試看中才有的一行：離開會換回哪一套
    private var tryingLine: String? {
        guard theme.previewing != nil else { return nil }
        let back = ThemeRule.shown(selected: theme.selected, previewing: nil, status: theme.status)
        return Words.themeTryingLine(Words.themeName(back))
    }
}

/// 主題頁的一列：那套的底色與主色、名字與一句說明、四個小色塊（主色、強調字、淡底、卡片）。
/// 使用中的打勾，沒買的有鎖，試看中的寫「試看中」。
struct ThemeRow: View {
    var palette: ThemePalette
    var isOn: Bool
    var isLocked: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.group) {
                swatch
                VStack(alignment: .leading, spacing: Tokens.ThemePage.rowGap) {
                    Text(palette.name)
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(palette.note)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                chips
                status
            }
            .padding(.vertical, Tokens.Layout.item)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(
            Words.themeRowA11y(
                palette.name,
                note: palette.note,
                locked: isLocked,
                trying: isLocked && isOn
            )
        )
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var swatch: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.ThemePage.swatchRadius)
        return shape
            .fill(palette.background)
            .overlay(shape.strokeBorder(palette.separator, lineWidth: Tokens.Shape.hairline))
            .overlay(
                Circle()
                    .fill(palette.accent)
                    .frame(width: Tokens.ThemePage.dot, height: Tokens.ThemePage.dot)
            )
            .frame(width: Tokens.ThemePage.swatch, height: Tokens.ThemePage.swatch)
    }

    /// 卡片色多半是白的：每塊描一圈分隔線色，放在白卡上才看得到
    private var chips: some View {
        let colors = [palette.accent, palette.accentText, palette.soft, palette.card]
        let line = Tokens.Shape.hairline
        return HStack(spacing: Tokens.ThemePage.chipGap) {
            ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                let shape = RoundedRectangle(cornerRadius: Tokens.ThemePage.chipRadius)
                shape
                    .fill(color)
                    .overlay(shape.strokeBorder(palette.separator, lineWidth: line))
                    .frame(width: Tokens.ThemePage.chip, height: Tokens.ThemePage.chip)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var status: some View {
        if isLocked, isOn {
            Text(Words.themeTrying)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.accentText)
        } else if isLocked {
            Image(systemName: "lock.fill")
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: Tokens.ThemePage.status)
        } else {
            Image(systemName: "checkmark")
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.accentText)
                .frame(width: Tokens.ThemePage.status)
                .opacity(isOn ? 1 : 0)
        }
    }
}

/// 主題頁上面那塊預覽：一張卡片，裡面一顆番茄與範例的一顆、兩顆膠囊（選中、沒選中）、主要按鈕。
/// 套著現在這套（試看中就是試看那套）。只是樣子，點不到。
struct ThemePreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            HStack(spacing: Tokens.Layout.group) {
                TomatoView(color: .red, size: Tokens.ThemePage.previewTomato)
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(Words.themePreviewDoing)
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(Words.themePreviewLen)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SettingsDivider()
            HStack(spacing: Tokens.Space.s) {
                let names = Array(Words.presetTags.prefix(2))
                ForEach(names, id: \.self) { name in
                    chip(name, isOn: name == names.first)
                }
            }
            BigButton(label: Words.start) {}
        }
        .padding(Tokens.Layout.cardPad)
        .background(
            Tokens.Colors.card,
            in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
        )
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.themePreviewA11y)
    }

    /// 跟分段選擇的膠囊同一個樣子：選中＝淡底＋強調字加粗
    private func chip(_ name: String, isOn: Bool) -> some View {
        Text(name)
            .font(isOn ? Tokens.Fonts.chip : Tokens.Fonts.sub)
            .foregroundStyle(isOn ? Tokens.Colors.accentText : Tokens.Colors.textPrimary)
            .frame(minHeight: Tokens.Shape.buttonCompact)
            .padding(.horizontal, Tokens.Space.m)
            .background(isOn ? Tokens.Colors.soft : Tokens.Colors.fillButton, in: Capsule())
    }
}
