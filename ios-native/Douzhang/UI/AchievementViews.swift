import SwiftUI

/// 一枚徽章：圓底＋圖示。沒解鎖是淡的，右下一把小鎖；驚喜型沒解鎖只有「？」。
struct AchievementBadge: View {
    var item: VeggieAchievement
    var isOn: Bool
    var size = Tokens.Achieve.badge

    var body: some View {
        let ink = isOn ? Tokens.Colors.accentText : Tokens.Colors.textTertiary
        ZStack {
            Circle().fill(
                isOn
                    ? Tokens.Colors.accent.opacity(Tokens.Achieve.fillOn)
                    : Tokens.Colors.textTertiary.opacity(Tokens.Achieve.fillOff)
            )
            Circle().strokeBorder(
                isOn ? Tokens.Colors.accent : ink.opacity(Tokens.Achieve.ringDim),
                lineWidth: isOn ? Tokens.Achieve.ringOn : Tokens.Achieve.ringOff
            )
            Image(systemName: isOn || !item.hidden ? item.icon : "questionmark")
                .resizable()
                .scaledToFit()
                .fontWeight(.semibold)
                .foregroundStyle(ink)
                .frame(width: size * Tokens.Achieve.icon, height: size * Tokens.Achieve.icon)
        }
        .frame(width: size, height: size)
        .overlay(alignment: .bottomTrailing) {
            if !isOn {
                Image(systemName: "lock.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Tokens.Colors.textTertiary)
                    .frame(width: size * Tokens.Achieve.lock, height: size * Tokens.Achieve.lock)
            }
        }
        .accessibilityHidden(true)
    }
}

/// 成就頁（設定裡點「成就」開的整頁）：上面已解鎖幾個與進度條，下面分組的徽章格子。
struct AchievementsPage: View {
    var book: VeggieAchievementBook
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(
            .adaptive(minimum: Tokens.Achieve.cell),
            spacing: Tokens.Layout.group,
            alignment: .top
        ),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                    header
                    ForEach(book.groups) { group in
                        section(group)
                    }
                    Text(Words.achievementsNote)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.vertical, Tokens.Layout.cardPad)
            }
            .background(Tokens.Colors.background.ignoresSafeArea())
            .navigationTitle(Words.achievements)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            HStack(alignment: .firstTextBaseline) {
                Text(Words.achievementsUnlocked)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                Spacer()
                Text(Words.achievementsCount(book.count, of: book.total))
                    .font(Tokens.Fonts.bodyStrong)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
            ProgressView(value: Double(book.count), total: Double(max(1, book.total)))
                .tint(Tokens.Colors.accent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.achievementsA11y(book.count, of: book.total))
    }

    private func section(_ group: AchievementGroup) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            Text(group.title)
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, alignment: .leading, spacing: Tokens.Layout.cardPad) {
                ForEach(group.items) { cell($0) }
            }
            .padding(Tokens.Layout.cardPad)
            .background(
                Tokens.Colors.card,
                in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard, style: .continuous)
            )
        }
    }

    private func cell(_ item: VeggieAchievement) -> some View {
        let isOn = book.isUnlocked(item.id)
        let secret = item.hidden && !isOn
        return VStack(spacing: Tokens.Layout.item) {
            AchievementBadge(item: item, isOn: isOn)
            Text(secret ? Words.achievementSecretTitle : item.title)
                .font(Tokens.Fonts.chip)
                .foregroundStyle(isOn ? Tokens.Colors.textPrimary : Tokens.Colors.textSecondary)
            Text(secret ? Words.achievementSecretDetail : item.detail)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Colors.textSecondary)
            if let date = book.unlockedAt(item.id) {
                Text(date.formatted(.dateTime.year().month().day()))
                    .font(Tokens.Fonts.caption)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textTertiary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.achievementA11y(item, isOn: isOn))
    }
}

/// 解鎖時從上面滑下來的提示：停幾秒自己收，點一下也收。減少動態時只淡入淡出。
struct AchievementBanner: ViewModifier {
    var book: VeggieAchievementBook
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let item = book.banner {
                banner(item)
                    .padding(.horizontal, Tokens.Layout.screenMargin)
                    .padding(.top, Tokens.Layout.tight)
                    .transition(
                        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
                    )
                    .task(id: item.id) {
                        try? await Task.sleep(for: .seconds(Tokens.Achieve.bannerSeconds))
                        withAnimation(Tokens.Motion.transition) { book.dismissBanner() }
                    }
            }
        }
        .animation(Tokens.Motion.transition, value: book.banner?.id)
    }

    private func banner(_ item: VeggieAchievement) -> some View {
        Button {
            withAnimation(Tokens.Motion.transition) { book.dismissBanner() }
        } label: {
            HStack(spacing: Tokens.Layout.group) {
                AchievementBadge(item: item, isOn: true, size: Tokens.Achieve.bannerBadge)
                VStack(alignment: .leading, spacing: .zero) {
                    Text(Words.achievementUnlockedCap)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                    Text(item.title)
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                }
                Spacer(minLength: .zero)
            }
            .padding(.horizontal, Tokens.Layout.cardPad)
            .padding(.vertical, Tokens.Layout.group)
            .background {
                // 影子只掛在膠囊底上，跟分頁列同一種
                Capsule()
                    .fill(Tokens.Colors.card)
                    .shadow(
                        color: Tokens.Colors.shadow.opacity(Tokens.Shape.tabShadow.opacity),
                        radius: Tokens.Shape.tabShadow.radius,
                        y: Tokens.Shape.tabShadow.y
                    )
            }
            .overlay(Capsule().strokeBorder(Tokens.Colors.fieldBorder))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Words.achievementBannerA11y(item))
        .accessibilityHint(Words.achievementBannerHint)
    }
}

extension View {
    /// 在畫面最外層掛一次：有新成就就從上面跳提示。
    func achievementBanner(_ book: VeggieAchievementBook) -> some View {
        modifier(AchievementBanner(book: book))
    }
}
