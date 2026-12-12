import Accessibility
import SwiftUI

/// 拿到新貼紙時從上面滑下來的一條（照豆鍵 AchievementBanner）：貼紙小圖＋「拿到新貼紙：名稱」。
/// 好幾張一起拿到合成一條「拿到 3 張新貼紙」。幾秒後自己收；不發通知、不蓋整頁。
struct AchievementBanner: View {
    let items: [VeggieAchievement]
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Tokens.Space.m) {
                if let first = items.first {
                    StickerView(item: first, got: true, size: Tokens.Achieve.bannerSticker)
                        .rotationEffect(.degrees(Tokens.Achieve.bannerTilt))
                }
                VStack(alignment: .leading, spacing: Tokens.Achieve.lineGap) {
                    Text(Words.achievementBannerTitle(items))
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Achieve.cream)
                    Text(hint)
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Achieve.creamSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Tokens.Space.s)
                Image(systemName: "chevron.right")
                    .font(Tokens.Fonts.caption.weight(.semibold))
                    .foregroundStyle(Tokens.Achieve.creamTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.leading, Tokens.Space.s)
            .padding(.trailing, Tokens.Space.card)
            .padding(.vertical, Tokens.Achieve.bannerPadV)
            .background(
                Tokens.Achieve.banner,
                in: RoundedRectangle(cornerRadius: Tokens.Achieve.bannerCorner)
            )
            .shadow(
                color: Tokens.Achieve.bannerShadow,
                radius: Tokens.Achieve.bannerShadowRadius,
                y: Tokens.Achieve.bannerShadowY
            )
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Achieve.bannerCorner))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Words.achievementBannerTitle(items))
        .accessibilityHint(hint)
    }

    private var hint: String {
        items.count == 1 ? Words.achievementBannerOneHint : Words.achievementBannerManyHint
    }
}

/// 掛在最外層一次（照豆鍵 ContentView）：新拿到的從上面滑下一條，5 秒自己收、又拿到就重新計時；
/// 點了一張就開那張的詳情（貼上來），好幾張就換到設定頁、打開所有成就。所有成就頁也從這裡開。
/// 聚焦模式（橫放的整頁時鐘）照跳，點了只收起來，不開直向的頁。
struct AchievementLayer: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 點了那一條（只有一張時）打開的詳情
    @State private var detail: VeggieAchievement?

    func body(content: Content) -> some View {
        @Bindable var model = model
        let book = model.achievements
        content
            .overlay(alignment: .top) {
                ZStack {
                    if !book.banner.isEmpty {
                        AchievementBanner(items: book.banner, onTap: open)
                            .padding(.horizontal, Tokens.Layout.screenMargin)
                            .padding(.top, Tokens.Space.xs)
                            .transition(transition)
                    }
                }
                .animation(motion, value: book.banner)
            }
            .task(id: book.banner) {
                guard !book.banner.isEmpty else { return }
                try? await Task.sleep(for: .seconds(Tokens.Achieve.bannerSeconds))
                guard !Task.isCancelled else { return }
                book.dismissBanner()
            }
            .onChange(of: book.banner.count) { old, new in
                guard new > old else { return }
                AccessibilityNotification.Announcement(
                    Words.achievementBannerTitle(book.banner)
                ).post()
            }
            .fullScreenCover(item: $detail) { item in
                AchievementDetail(item: item, startsFresh: book.isFresh(item.id))
            }
            .sheet(isPresented: $model.allAchievementsOpen) {
                AchievementsPage()
            }
    }

    /// 減少動態開著：淡入淡出，不滑
    private var transition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }

    private var motion: Animation? {
        reduceMotion ? nil : Tokens.Achieve.bannerMotion
    }

    private func open() {
        let book = model.achievements
        let tapped = book.banner
        book.dismissBanner()
        guard !model.zenOn else { return }
        if tapped.count == 1, let one = tapped.first {
            detail = one
        } else {
            // 計時中鎖在主畫面，不換頁，直接開所有成就
            if model.phase != .focus {
                model.page = .settings
            }
            model.allAchievementsOpen = true
        }
    }
}

extension View {
    /// 在畫面最外層掛一次：有新成就就從上面跳提示。
    func achievementBanner() -> some View {
        modifier(AchievementLayer())
    }
}
