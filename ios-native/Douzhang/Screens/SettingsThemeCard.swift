import SwiftUI

/// 設定頁「成就」下面那張主題卡（12-13 晚上，設計稿 M 的 ThemeA）。
/// 上面「主題」＋右邊灰字現在這套，點了開主題頁（每套的說明、試看、購買）；中間一排七個色塊，
/// 左半是那套的底色、右半是主色，選中的外面一圈選取框；最下面一句灰字。
/// 介面改版 DD6：白色圓角卡換成像素框的面板、圓片換成方的色塊；色塊上的顏色照舊讀 ThemePalette。
/// 點色塊走主題頁同一條路（ThemeState.pick）：能用的直接換、存進手機；要完整版的那幾套先試看，
/// 同時打開主題頁（試看只在那一頁有效，關掉就換回原本那套，跟主題頁點一列一樣）。
struct SettingsThemeCard: View {
    @State private var open = false

    private var theme: ThemeState {
        ThemeState.shared
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            head
            HStack(spacing: .zero) {
                ForEach(ThemePalette.all, id: \.id) { palette in
                    chip(palette)
                }
            }
            foot
        }
        .padding(Tokens.Layout.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        // 主題頁開著時那邊自己震，這裡不跟著再震一次
        .haptic(.selection, trigger: theme.palette.id) { _ in !open }
        .sheet(isPresented: $open) {
            ThemeScreen()
        }
        .task { await openThemeForShot() }
    }

    /// 「主題　藕紫 ›」：點了開主題頁看每一套的說明
    private var head: some View {
        Button {
            open = true
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
                Text(Words.theme)
                    .font(Tokens.PixelSettings.headFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                Spacer(minLength: Tokens.Space.s)
                Text(theme.palette.name)
                    .font(Tokens.PixelSettings.valueFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                PixelSettingsTail(tail: .push)
            }
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.themeCardHeadA11y(theme.palette.name))
        .accessibilityHint(Words.themeCardMoreHint)
        .accessibilityAddTraits(.isHeader)
    }

    /// 一個色塊：點擊範圍是整格（至少 44），色塊本身線裡面 30
    private func chip(_ palette: ThemePalette) -> some View {
        let isOn = palette.id == theme.palette.id
        let isLocked = !ThemeRule.canApply(palette.id, status: theme.status)
        return Button {
            pick(palette.id, isLocked: isLocked)
        } label: {
            ThemeDot(palette: palette, isOn: isOn, isLocked: isLocked)
                .frame(maxWidth: .infinity, minHeight: Tokens.ThemeCard.tap)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.themeChipA11y(palette.name, locked: isLocked))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// 一句灰字。12-15 起番茄五色七套都一樣，原本這裡那排「這套的番茄色」小圓拿掉
    private var foot: some View {
        PixelSettingsNote(text: Words.themeCardLine)
    }

    private func pick(_ id: ThemeID, isLocked: Bool) {
        theme.pick(id)
        if isLocked {
            open = true
        }
    }

    /// 開發版截圖走查：排版好了再開主題頁，跟點標題那一列同一條路。
    private func openThemeForShot() async {
        guard LaunchOptions.opensTheme else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        open = true
    }
}

/// 主題卡的一個色塊：細線的像素框，左半底色、右半主色（顏色照舊讀那一套的 ThemePalette）。
/// 選中的外面隔一點再一圈選取框；要完整版的右下角一個小鎖。
struct ThemeDot: View {
    var palette: ThemePalette
    var isOn: Bool
    var isLocked: Bool

    var body: some View {
        let side = Tokens.PixelSettings.themeChip
        HStack(spacing: .zero) {
            palette.background
            palette.accent
        }
        .frame(width: side, height: side)
        .pixelFrame(fill: palette.accent, unit: Tokens.Pixel.unitSmall)
        .overlay(alignment: .bottomTrailing) { lock }
        .modifier(PixelSettingsPick(isOn: isOn))
        .accessibilityHidden(true)
    }

    /// 鎖：亮階羊皮紙的小方塊，外面一圈線，凸出色塊的右下角一點
    @ViewBuilder private var lock: some View {
        if isLocked {
            PixelSettingsGlyphView(kind: .lock, size: Tokens.PixelSettings.lockBox)
                .foregroundStyle(Tokens.Pixel.ink)
                .background(Tokens.Pixel.parchHi)
                .padding(Tokens.Pixel.unitSmall)
                .background(Tokens.Pixel.line)
                .offset(x: Tokens.PixelSettings.lockShift, y: Tokens.PixelSettings.lockShift)
        }
    }
}
