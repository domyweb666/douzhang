import SwiftUI

/// 設定頁最上面的「成就」：土色的像素面板（介面改版 DD6；原本照豆鍵是深綠卡），標題和拿到幾張，
/// 一排橫滑的小貼紙卡（新拿到的、最近拿到的、快拿到的），最下面一列「所有成就 ›」。
/// 土色淺深外觀都是暗的，上面的字固定用亮的（Tokens.PixelSettings.onSoil）。貼紙照原本的畫。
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
            seeAllRow
        }
        .pixelFrame(fill: Tokens.Pixel.soil)
        .fullScreenCover(item: $detail) { item in
            AchievementDetail(item: item, startsFresh: look.book.isFresh(item.id))
        }
        .task { await openAllForShot() }
    }

    /// 開發版截圖走查：排版好了再開所有成就，跟點最下面那一列同一條路。
    private func openAllForShot() async {
        guard LaunchOptions.opensAchievements else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        model.allAchievementsOpen = true
    }

    private func header(_ look: AchievementLook) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
            Text(Words.achievements)
                .font(Tokens.PixelSettings.headFont)
                .foregroundStyle(Tokens.PixelSettings.onSoil)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Tokens.Space.s)
            Text(Words.achievementsScore(look.book.count, of: look.book.total))
                .font(Tokens.PixelSettings.capFont)
                .foregroundStyle(Tokens.PixelSettings.onSoil)
        }
        .padding(.horizontal, Tokens.Achieve.entryPadH)
        .padding(.top, Tokens.Space.m)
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
                    .font(Tokens.PixelSettings.capFont)
                    .foregroundStyle(Tokens.PixelSettings.onSoil)
                Text(caption(item, date: date, look: look))
                    .font(Tokens.PixelSettings.noteFont)
                    .foregroundStyle(Tokens.PixelSettings.onSoilSub)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Tokens.Achieve.stripCardPadH)
            .padding(.top, Tokens.Space.s)
            .padding(.bottom, Tokens.Achieve.stripCardPadBottom)
            .frame(width: cardWidth)
            .pixelFrame(fill: Tokens.PixelSettings.badge, unit: Tokens.Pixel.unitSmall)
            .overlay(alignment: .topTrailing) {
                if fresh {
                    AchievementNewTag()
                }
            }
            .contentShape(Rectangle())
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
                Text(Words.achievementsSeeAll)
                    .font(Tokens.PixelSettings.rowFont)
                    .foregroundStyle(Tokens.PixelSettings.onSoil)
                Spacer(minLength: Tokens.Space.s)
                PixelSettingsTail(tail: .push, color: Tokens.PixelSettings.onSoil)
            }
            .padding(.horizontal, Tokens.Achieve.entryPadH)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
    }
}
