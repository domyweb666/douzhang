import SwiftUI

// 成就共用的小元件（照豆鍵 App/Achievements/AchievementStyle.swift）：貼紙、進度環、金色按鈕、
// 金框膠囊、「新」。配色、尺寸、動畫都在 Tokens.Achieve。

/// 一張貼紙。拿到的是原圖；沒拿到的是同一張圖壓成半透明白剪影（白邊的輪廓還在），
/// 累積型疊一圈進度環，驚喜型疊一個問號。圖不給讀屏唸，名字和狀態由外面那一層唸。
/// 圖在 Assets.xcassets/Stickers/<成就代號>。
struct StickerView: View {
    let item: VeggieAchievement
    let got: Bool
    let size: CGFloat
    /// 進度環的百分比；nil 不畫環
    var percent: Int?

    var body: some View {
        ZStack {
            if got {
                Self.image(item)
                    .resizable()
                    .scaledToFit()
                    .shadow(
                        color: Tokens.Achieve.stickerShadow,
                        radius: size * Tokens.Achieve.shadowRadius,
                        y: size * Tokens.Achieve.shadowY
                    )
            } else {
                Self.image(item)
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .foregroundStyle(
                        item.hidden ? Tokens.Achieve.silhouetteSecret : Tokens.Achieve.silhouette
                    )
                mark
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    static func image(_ item: VeggieAchievement) -> Image {
        Image("Stickers/" + item.id)
    }

    @ViewBuilder private var mark: some View {
        if item.hidden {
            Text(Words.achievementSecretMark)
                .font(Tokens.Achieve.mark(size))
                .foregroundStyle(Tokens.Achieve.secretMark)
                .offset(y: size * Tokens.Achieve.markLift)
        } else if let percent {
            StickerRing(percent: percent, size: size)
        }
    }
}

/// 剪影中間的一圈進度和百分比
private struct StickerRing: View {
    let percent: Int
    let size: CGFloat

    var body: some View {
        let line = size * Tokens.Achieve.ringLine
        ZStack {
            Circle()
                .stroke(Tokens.Achieve.ringTrack, lineWidth: line)
            Circle()
                .trim(from: .zero, to: CGFloat(percent) / 100)
                .stroke(Tokens.Achieve.gold, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(Tokens.Motion.ringStart))
            Text(Words.achievementPercent(percent))
                .font(Tokens.Achieve.ringPercent(size))
                .foregroundStyle(Tokens.Achieve.cream)
        }
        .frame(width: size * Tokens.Achieve.ringSide, height: size * Tokens.Achieve.ringSide)
        .offset(y: size * Tokens.Achieve.markLift)
    }
}

/// 深綠底上的金色實心按鈕（詳情最下面的「關閉」）
struct AchievementButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .font(Tokens.Fonts.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(Tokens.Achieve.onGold)
            .padding(.horizontal, Tokens.Space.card)
            .padding(.vertical, Tokens.Space.s)
            .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapPrimary)
            .background(Tokens.Achieve.gold, in: Capsule())
            .contentShape(Capsule())
            .scaleEffect(pressed && !reduceMotion ? Tokens.Motion.pressScale : 1)
            .opacity(pressed && reduceMotion ? Tokens.Opacity.pressed : 1)
            .animation(Tokens.Motion.press, value: pressed)
    }
}

/// 金框小膠囊：詳情最上面的日期
struct AchievementPill: View {
    let text: String
    var color = Tokens.Achieve.gold

    var body: some View {
        Text(text)
            .font(Tokens.Achieve.pill)
            .foregroundStyle(color)
            .padding(.horizontal, Tokens.Achieve.pillPadH)
            .padding(.vertical, Tokens.Space.xs)
            .overlay {
                Capsule().strokeBorder(color, lineWidth: Tokens.Achieve.pillLine)
            }
    }
}

/// 卡片右上角的「新」
struct AchievementNewTag: View {
    var body: some View {
        Text(Words.achievementNew)
            .font(Tokens.Achieve.newTag)
            .foregroundStyle(Tokens.Achieve.onGold)
            .padding(.horizontal, Tokens.Space.s)
            .padding(.vertical, Tokens.Achieve.tagPadV)
            .background(Tokens.Achieve.gold, in: Capsule())
            .padding(Tokens.Space.s)
            .accessibilityHidden(true)
    }
}

/// 畫面要的那幾樣，從成就本和紀錄一起算（豆鍵的 AchievementSnapshot）
@MainActor
struct AchievementLook {
    let book: VeggieAchievementBook
    let counts: [String: AchievementCount]

    init(_ model: AppModel) {
        book = model.achievements
        counts = TomatoAchievements.counts(model.state)
    }

    func date(_ item: VeggieAchievement) -> Date? {
        book.unlockedAt(item.id)
    }

    func percent(_ item: VeggieAchievement) -> Int? {
        TomatoAchievements.ringPercent(item, got: date(item) != nil, counts: counts)
    }

    /// 還沒拿到的累積型數到多少：「6／10」；沒數到是 nil
    func count(_ item: VeggieAchievement) -> String? {
        guard !item.hidden, let count = counts[item.id], count.value > 0 else { return nil }
        return Words.achievementCount(count.value, of: count.goal)
    }
}
