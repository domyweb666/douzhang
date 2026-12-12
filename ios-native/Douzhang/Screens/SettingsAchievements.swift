import SwiftUI

/// 設定頁最上面的「成就」（照豆鍵 AchievementsEntry）：深綠卡，標題和拿到幾張，
/// 一排橫滑的小貼紙卡（新拿到的、最近拿到的、快拿到的），最下面一列「所有成就 ›」。
struct SettingsAchievements: View {
    @Environment(AppModel.self) private var model
    @State private var detail: VeggieAchievement?
    @ScaledMetric(relativeTo: .body) private var cardWidth = Tokens.Achieve.stripCard
    @ScaledMetric(relativeTo: .body) private var stickerSize = Tokens.Achieve.stripSticker

    var body: some View {
        let look = AchievementLook(model)
        let strip = TomatoAchievements.strip(
            unlocked: look.book.unlocked, fresh: look.book.fresh, counts: look.counts
        )
        VStack(alignment: .leading, spacing: .zero) {
            header(look)
            if !strip.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Tokens.Achieve.stripGap) {
                        ForEach(strip) { card($0, look: look) }
                    }
                    .padding(.horizontal, Tokens.Achieve.stripPadH)
                    .padding(.vertical, Tokens.Space.m)
                    .background(PromptTouches())
                }
            }
            Rectangle()
                .fill(Tokens.Achieve.separator)
                .frame(height: Tokens.Shape.hairline)
            seeAllRow
        }
        .background(
            Tokens.Achieve.background,
            in: RoundedRectangle(cornerRadius: Tokens.Achieve.corner)
        )
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Achieve.corner))
        .shadow(
            color: Tokens.Colors.shadow.opacity(DomyTokens.Elevation.level1.opacity),
            radius: DomyTokens.Elevation.level1.radius,
            y: DomyTokens.Elevation.level1.y
        )
        .fullScreenCover(item: $detail) { item in
            AchievementDetail(item: item, startsFresh: look.book.isFresh(item.id))
        }
    }

    private func header(_ look: AchievementLook) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
            Text(Words.achievements)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Achieve.cream)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Tokens.Space.s)
            Text(Words.achievementsScore(look.book.count, of: look.book.total))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Achieve.creamSecondary)
        }
        .padding(.horizontal, Tokens.Achieve.entryPadH)
        .padding(.top, Tokens.Space.card)
        .padding(.bottom, Tokens.Space.xs)
    }

    /// 一張小卡：貼紙、名稱、拿到那天或數到多少
    private func card(_ item: VeggieAchievement, look: AchievementLook) -> some View {
        let date = look.date(item)
        let percent = look.percent(item)
        let fresh = look.book.isFresh(item.id)
        return Button {
            detail = item
        } label: {
            VStack(spacing: Tokens.Achieve.lineGap) {
                StickerView(item: item, got: date != nil, size: stickerSize, percent: percent)
                Text(Words.achievementShownTitle(item, got: date != nil))
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Achieve.cream)
                Text(caption(item, date: date, look: look))
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Achieve.creamSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Tokens.Achieve.stripCardPadH)
            .padding(.top, Tokens.Space.s)
            .padding(.bottom, Tokens.Achieve.stripCardPadBottom)
            .frame(width: cardWidth)
            .background(
                Tokens.Achieve.card,
                in: RoundedRectangle(cornerRadius: Tokens.Achieve.stripCorner)
            )
            .overlay(alignment: .topTrailing) {
                if fresh {
                    AchievementNewTag()
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Achieve.stripCorner))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Words.achievementSpoken(item, date: date, percent: percent))
        .accessibilityValue(fresh ? Words.achievementNew : "")
    }

    /// 「12/13 拿到」「6／10」
    private func caption(_ item: VeggieAchievement, date: Date?, look: AchievementLook) -> String {
        if let date {
            return Words.achievementGotOnShort(date)
        }
        return look.count(item) ?? Words.achievementNotYet
    }

    private var seeAllRow: some View {
        Button {
            model.allAchievementsOpen = true
        } label: {
            HStack(spacing: Tokens.Space.m) {
                Image(systemName: "seal")
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Achieve.gold)
                    .frame(width: Tokens.Space.section)
                    .accessibilityHidden(true)
                Text(Words.achievementsSeeAll)
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Achieve.cream)
                Spacer(minLength: Tokens.Space.s)
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Achieve.creamTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Tokens.Achieve.entryPadH)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
    }
}
