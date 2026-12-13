import SwiftUI

/// 設定頁「成就」下面那張主題卡（12-13 晚上，設計稿 M 的 ThemeA）。
/// 上面「主題」＋右邊灰字現在這套，點了開主題頁（每套的說明、試看、購買）；中間一排七個圓片，
/// 左上半是那套的底色、右下半是主色，選中的外面一圈主色；最下面這套的四顆番茄色＋一句灰字。
/// 點圓片走主題頁同一條路（ThemeState.pick）：能用的直接換、存進手機；要完整版的那幾套先試看，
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
        .background(Tokens.Colors.card, in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
        // 主題頁開著時那邊自己震，這裡不跟著再震一次
        .haptic(.selection, trigger: theme.palette.id) { _ in !open }
        .sheet(isPresented: $open) {
            ThemeScreen()
        }
        .task { await openThemeForShot() }
    }

    /// 「主題　鼠尾草 ›」：點了開主題頁看每一套的說明
    private var head: some View {
        Button {
            open = true
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
                Text(Words.theme)
                    .font(Tokens.Fonts.title3)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Spacer(minLength: Tokens.Space.s)
                Text(theme.palette.name)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Colors.textTertiary)
            }
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.themeCardHeadA11y(theme.palette.name))
        .accessibilityHint(Words.themeCardMoreHint)
        .accessibilityAddTraits(.isHeader)
    }

    /// 一個圓片：點擊範圍是整格（至少 44），圓片本身 36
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

    /// 這套的四顆番茄色（工作、生活、娛樂、休息）＋一句灰字
    private var foot: some View {
        HStack(spacing: Tokens.ThemeCard.tomatoGap) {
            ForEach(TomatoColor.choices, id: \.self) { color in
                Circle()
                    .fill(Tokens.Tomato.fill(color))
                    .overlay(
                        Circle().strokeBorder(
                            Tokens.Tomato.ink.color,
                            lineWidth: Tokens.ThemeCard.tomatoLine
                        )
                    )
                    .frame(width: Tokens.ThemeCard.tomato, height: Tokens.ThemeCard.tomato)
                    .accessibilityHidden(true)
            }
            Text(Words.themeCardLine)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .padding(.leading, Tokens.Space.xs)
        }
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

/// 主題卡的一個圓片：左上半底色、右下半主色。選中的外面隔一圈卡片色再一圈主色；
/// 沒選中的描一圈分隔線色（底色多半很淺，放在白卡上才看得到邊）；要完整版的右下角一個小鎖。
struct ThemeDot: View {
    var palette: ThemePalette
    var isOn: Bool
    var isLocked: Bool

    var body: some View {
        let half = Tokens.ThemeCard.split
        let split = LinearGradient(
            stops: [
                Gradient.Stop(color: palette.background, location: 0),
                Gradient.Stop(color: palette.background, location: half),
                Gradient.Stop(color: palette.accent, location: half),
                Gradient.Stop(color: palette.accent, location: 1),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        ZStack {
            if isOn {
                Circle()
                    .strokeBorder(palette.accent, lineWidth: Tokens.ThemeCard.ring)
                    .frame(width: Tokens.ThemeCard.ringSize, height: Tokens.ThemeCard.ringSize)
            }
            Circle()
                .fill(split)
                .overlay(
                    Circle().strokeBorder(Tokens.Colors.separator, lineWidth: Tokens.Shape.hairline)
                )
                .frame(width: Tokens.ThemeCard.dot, height: Tokens.ThemeCard.dot)
                .overlay(alignment: .bottomTrailing) { lock }
        }
        .frame(width: Tokens.ThemeCard.ringSize, height: Tokens.ThemeCard.ringSize)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var lock: some View {
        if isLocked {
            Image(systemName: "lock.fill")
                .font(Tokens.ThemeCard.lock)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .padding(Tokens.ThemeCard.lockPad)
                .background(Tokens.Colors.card, in: Circle())
                .offset(x: Tokens.ThemeCard.lockPad, y: Tokens.ThemeCard.lockPad)
        }
    }
}
