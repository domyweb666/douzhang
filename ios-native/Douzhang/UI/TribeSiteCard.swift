import SwiftUI

/// 村子頁那一張卡：正在蓋哪一棟、蓋到哪。點了看是哪位神管的（TribeSiteSheet）。
/// 三棟都蓋好的標籤只寫一句，不能點。
struct TribeSiteCard: View {
    var line: TribeLine
    var onOpen: () -> Void

    var body: some View {
        if line.next == .done {
            TribeNote(text: WordsTribeUI.allDone(line))
        } else {
            Button(action: onOpen) { card }
                .buttonStyle(PressStyle())
                .accessibilityLabel(WordsTribeUI.siteSpoken(line))
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            Text(WordsTribeUI.siteTitle)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
            HStack(spacing: Tokens.Layout.group) {
                PixelRise(line: line, share: line.share, size: Tokens.TribePage.icon)
                TribeProgress(line: line)
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Colors.textTertiary)
            }
        }
        .modifier(TribeCardLook())
        .contentShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
    }
}

/// 房子名、進度條、「50 / 300 分鐘」。
struct TribeProgress: View {
    var line: TribeLine

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(WordsTribeUI.siteName(line))
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .multilineTextAlignment(.leading)
            TribeBar(share: line.share, color: line.color)
            Text(WordsTribeUI.siteAmount(line))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .modifier(NumberChange(value: line.have))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 進度條：走過的那段是標籤的顏色。讀屏略過（旁邊有字）。
struct TribeBar: View {
    var share: Double
    var color: TomatoColor

    var body: some View {
        Capsule()
            .fill(Tokens.Colors.fillButton)
            .frame(height: Tokens.TribePage.bar)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Tokens.Tomato.fill(color))
                        .frame(width: proxy.size.width * min(max(share, 0), 1))
                }
            }
            .clipShape(Capsule())
            .accessibilityHidden(true)
    }
}

/// 只有一句話的卡（還沒有火、三棟都蓋好了）。
struct TribeNote: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .modifier(TribeCardLook())
    }
}

/// 點「正在蓋」看到的半頁：大圖、進度、哪位神管這一棟、還要多久。
struct TribeSiteSheet: View {
    var line: TribeLine

    var body: some View {
        SheetCard(title: WordsTribeUI.siteName(line)) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                PixelRise(line: line, share: line.share, size: Tokens.TribePage.iconLarge)
                    .frame(maxWidth: .infinity)
                TribeBar(share: line.share, color: line.color)
                Text(WordsTribeUI.siteAmount(line))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                Text(WordsTribeUI.siteDetail(line))
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
