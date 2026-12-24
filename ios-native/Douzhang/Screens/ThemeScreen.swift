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
                    Button(Words.themeDone) { dismiss() }
                        .buttonStyle(PixelTextStyle())
                }
                Text(Words.theme)
                    .font(Tokens.Fonts.largeTitle)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                ThemePreview()
            }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.top, Tokens.Layout.item)
            .padding(.bottom, Tokens.Layout.group)
            list
        }
        .background(Tokens.Pixel.parch.ignoresSafeArea())
        .veggieStyle(.pixel)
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
                        .font(Tokens.PixelSettings.rowFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                    Text(palette.note)
                        .font(Tokens.PixelSettings.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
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

    /// 前面的大色塊：細線的像素框，左半那套的底色、右半主色（跟主題卡上的色塊同一種畫法）
    private var swatch: some View {
        let side = Tokens.PixelSettings.themeSwatch
        return HStack(spacing: .zero) {
            palette.background
            palette.accent
        }
        .frame(width: side, height: side)
        .pixelFrame(fill: palette.accent, unit: Tokens.Pixel.unitSmall)
        .accessibilityHidden(true)
    }

    /// 四個小色塊：顏色照舊讀那一套的 ThemePalette，每塊外面一圈線
    private var chips: some View {
        let colors = [palette.accent, palette.accentText, palette.soft, palette.card]
        return HStack(spacing: Tokens.ThemePage.chipGap) {
            ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                PixelSwatch(color: color, size: Tokens.PixelSettings.themeBit)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var status: some View {
        if isLocked, isOn {
            Text(Words.themeTrying)
                .font(Tokens.PixelSettings.capFont)
                .foregroundStyle(Tokens.Pixel.ink)
        } else if isLocked {
            PixelSettingsGlyphView(kind: .lock)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .frame(width: Tokens.ThemePage.status)
        } else {
            PixelSettingsGlyphView(kind: .check)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(width: Tokens.ThemePage.status)
                .opacity(isOn ? 1 : 0)
        }
    }
}

/// 主題頁上面那塊預覽：一張面板，裡面一個色塊與範例的一趟、兩個小牌子（選中、沒選中）、主按鈕。
/// 套著現在這套（試看中就是試看那套）。只是樣子，點不到。
/// 介面改版 DD6：換成像素介面的零件，跟著主題換的是主按鈕、選中的牌子與羊皮紙（PixelPalette）。
struct ThemePreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            HStack(spacing: Tokens.Layout.group) {
                PixelSwatch(
                    color: Tokens.Tomato.pod,
                    size: Tokens.PixelSettings.themeChip,
                    edge: Tokens.Pixel.unit
                )
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(Words.themePreviewDoing)
                        .font(Tokens.PixelSettings.rowFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                    Text(Words.themePreviewLen)
                        .font(Tokens.PixelSettings.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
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
            PixelButton(label: Words.start, size: .mid) {}
        }
        .padding(Tokens.Layout.cardPad)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.themePreviewA11y)
    }

    /// 兩個標籤的小牌子：選中的是主題色底、沒選中的是暗階的紙（細線的像素框）
    private func chip(_ name: String, isOn: Bool) -> some View {
        Text(name)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(isOn ? Tokens.Pixel.onMain : Tokens.Pixel.ink)
            .frame(minHeight: Tokens.Shape.buttonCompact)
            .padding(.horizontal, Tokens.Space.m)
            .pixelFrame(
                fill: isOn ? Tokens.Pixel.main : Tokens.Pixel.parchLo,
                unit: Tokens.Pixel.unitSmall
            )
    }
}
