import SwiftUI

/// 部落頁的「神職」那一區：設定裡現在有的每個標籤一條線，照設定的順序。
struct TribeLines: View {
    var lines: [TribeLine]
    var onBuild: (TribeLine) -> Void

    var body: some View {
        SettingsSection(title: WordsTribeUI.linesTitle) {
            ForEach(lines) { line in
                if line.id != lines.first?.id {
                    SettingsDivider()
                }
                TribeLineRow(line: line) { onBuild(line) }
            }
        }
    }
}

/// 一條線：神職名、標籤名、累計神力；下面三棟的小圖（還沒蓋的是淡灰剪影）與名字；
/// 最下面是下一棟現在怎樣，可以蓋的時候換成一顆「蓋○○」的鈕。
/// 讀屏：上面那些合成一個元素念出整條線的狀態，鈕自己一個。
struct TribeLineRow: View {
    var line: TribeLine
    var onBuild: () -> Void

    private var canBuild: Bool {
        line.next == .canBuild
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                head
                icons
                if !canBuild {
                    status
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WordsTribeUI.lineSpoken(line))
            if canBuild {
                CompactButton(
                    label: WordsTribeUI.build(
                        WordsTribe.buildingName(line.god, tier: line.built + 1)
                    ),
                    action: onBuild
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Tokens.Layout.cardPad)
    }

    private var head: some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
            Text(WordsTribe.godName(line.god))
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
            Text(line.tagName)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .lineLimit(1)
            Spacer(minLength: Tokens.Layout.item)
            if let power = WordsTribeUI.powerText(line) {
                Text(power)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
                    .layoutPriority(1)
            }
        }
    }

    /// 三棟平分寬度，照時代先後由左到右。
    private var icons: some View {
        HStack(alignment: .top, spacing: Tokens.Layout.item) {
            ForEach(1 ... TribeRule.tiers, id: \.self) { tier in
                building(tier)
            }
        }
    }

    private func building(_ tier: Int) -> some View {
        let isBuilt = tier <= line.built
        return VStack(spacing: Tokens.Layout.tight) {
            PixelIcon(
                god: line.god,
                tier: tier,
                color: line.color,
                built: isBuilt,
                size: Tokens.TribePage.icon
            )
            // 蓋好的那一刻：淡灰的剪影淡出、上了色的淡入
            .id(isBuilt)
            .transition(.opacity)
            Text(WordsTribe.buildingName(line.god, tier: tier))
                .font(Tokens.Fonts.caption)
                .foregroundStyle(
                    isBuilt ? Tokens.Colors.textPrimary : Tokens.Colors.textSecondary
                )
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var status: some View {
        Text(WordsTribeUI.nextLine(line))
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
    }
}
