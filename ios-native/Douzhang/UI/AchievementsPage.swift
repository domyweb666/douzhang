import SwiftUI

/// 所有成就（照豆鍵 AchievementsView）：拿到幾張、分組的兩欄格子（字放很大時改一欄）。
/// 土色的底、亮的字，一格是細線的像素框（介面改版 DD6；原本是深綠底圓角卡）。點一格開那張的詳情。從設定頁成就卡最下面那列、或拿到好幾張時點上面那一條打開。
struct AchievementsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
    @State private var detail: VeggieAchievement?
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize = Tokens.Achieve.scoreSize
    @ScaledMetric(relativeTo: .body) private var stickerSize = Tokens.Achieve.sticker

    var body: some View {
        let look = AchievementLook(model)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Space.section) {
                    score(look)
                    ForEach(look.book.groups) { group in
                        section(group, look: look)
                    }
                }
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.top, Tokens.Space.s)
                .padding(.bottom, Tokens.Space.section)
                .background(PromptTouches())
            }
            .background(Tokens.Pixel.soil.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(barTone, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                        .tint(Tokens.PixelSettings.onSoil)
                }
            }
        }
        .fullScreenCover(item: $detail) { item in
            AchievementDetail(item: item, startsFresh: look.book.isFresh(item.id))
        }
    }

    /// 導覽列固定用深色版的字：土色要先照現在的深淺定好，不然淺色時頂端會深一截
    private var barTone: Color {
        Tokens.Pixel.soilTint.rgb(dark: scheme == .dark).color
    }

    private func score(_ look: AchievementLook) -> some View {
        let total = look.book.total
        return VStack(alignment: .leading, spacing: Tokens.Space.xs) {
            Text(Words.achievements)
                .font(Tokens.Fonts.largeTitle)
                .foregroundStyle(Tokens.PixelSettings.onSoil)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
                Text(look.book.count.formatted())
                    .font(Tokens.Achieve.score(scoreSize))
                    .foregroundStyle(Tokens.PixelSettings.onSoil)
                Text(Words.achievementsScoreTail(total))
                    .font(Tokens.Fonts.section)
                    .foregroundStyle(Tokens.PixelSettings.onSoilSub)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Words.achievementsScore(look.book.count, of: total))
        }
    }

    /// 一組：標題、小字、拿到幾張，下面兩欄格子（字放很大時改一欄）
    private func section(_ group: AchievementGroup, look: AchievementLook) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Space.m) {
            sectionHeader(group, look: look)
            if typeSize.isAccessibilitySize {
                VStack(spacing: Tokens.Space.m) {
                    ForEach(group.items) { card($0, look: look) }
                }
            } else {
                Grid(horizontalSpacing: Tokens.Space.m, verticalSpacing: Tokens.Space.m) {
                    ForEach(Self.pairs(group.items), id: \.self) { pair in
                        GridRow {
                            ForEach(pair) { card($0, look: look) }
                        }
                    }
                }
            }
        }
    }

    private func sectionHeader(_ group: AchievementGroup, look: AchievementLook) -> some View {
        let got = group.items.filter { look.date($0) != nil }.count
        return HStack(alignment: .firstTextBaseline, spacing: Tokens.Space.s) {
            Text(group.title)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.PixelSettings.onSoil)
                .accessibilityAddTraits(.isHeader)
            Text(Words.achievementGroupNote(group.title))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.PixelSettings.onSoilSub)
            Spacer(minLength: Tokens.Space.s)
            Text(Words.achievementsGroupCount(got, of: group.items.count))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.PixelSettings.onSoilSub)
        }
        .padding(.horizontal, Tokens.Space.xs)
    }

    /// 一格：貼紙、名稱、條件。條件不截斷，同一排兩格一樣高
    private func card(_ item: VeggieAchievement, look: AchievementLook) -> some View {
        let date = look.date(item)
        let got = date != nil
        let percent = look.percent(item)
        let fresh = look.book.isFresh(item.id)
        return Button {
            detail = item
        } label: {
            VStack(spacing: Tokens.Space.xs) {
                StickerView(item: item, got: got, size: stickerSize, percent: percent)
                    .padding(.bottom, Tokens.Space.xs)
                Text(Words.achievementShownTitle(item, got: got))
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(
                        got ? Tokens.PixelSettings.onSoil : Tokens.PixelSettings.onSoilSub
                    )
                Text(Words.achievementShownDetail(item, got: got))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.PixelSettings.onSoilSub)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Tokens.Achieve.cardPadH)
            .padding(.top, Tokens.Achieve.cardPadTop)
            .padding(.bottom, Tokens.Achieve.cardPadBottom)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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

    /// 兩個一組（一排兩格）
    private static func pairs(_ items: [VeggieAchievement]) -> [[VeggieAchievement]] {
        stride(from: 0, to: items.count, by: 2).map {
            Array(items[$0 ..< min($0 + 2, items.count)])
        }
    }
}
