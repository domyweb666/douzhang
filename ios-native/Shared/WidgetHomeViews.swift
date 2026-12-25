import AppIntents
import SwiftUI
import UIKit

/// app 畫好的部落小圖，淺色、深色各一張；還沒有就是 nil（小工具自己畫天、地、營火）。
struct WidgetSceneArt {
    var light: UIImage?
    var dark: UIImage?
}

/// 桌面小的那張（丙）：logo 營火、點陣數字、下面一行字。底色由外面放
/// （擴充用 containerBackground，待機模式系統才拿得掉；樣本頁自己墊）。沒有鈕，點了開 app。
struct WidgetSmallView: View {
    var pack: WidgetPack
    var face: WidgetFace
    var today: WidgetToday?

    var body: some View {
        VStack(spacing: WidgetTokens.smallGap) {
            WidgetFire(cell: WidgetTokens.smallFire, inks: pack.inks.fire)
            middle
            Text(caption)
                .font(WidgetTokens.label)
                .foregroundStyle(pack.inks.onSoilSub.color)
                .lineLimit(1)
                .minimumScaleFactor(WidgetTokens.smallestScale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(WidgetTokens.smallPad)
        .dynamicTypeSize(...WidgetTokens.largestType)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pack.line(face, today: today))
    }

    /// 中間那一排：專注中剩幾分；到點那句；還沒開始是今天多久（今天沒做過就空著）。
    @ViewBuilder private var middle: some View {
        let ink = pack.inks.onSoil.color
        switch face {
        case let .focus(left, _):
            WidgetCount(
                digits: String(left),
                unit: pack.words.minute,
                cell: WidgetTokens.smallDigit,
                color: ink
            )
        case .ripe:
            Text(pack.words.ripe)
                .font(WidgetTokens.unit)
                .foregroundStyle(ink)
        case .idle:
            if let today {
                WidgetCount(
                    digits: today.digits,
                    unit: today.hasUnit ? pack.words.minute : "",
                    cell: WidgetTokens.smallDigit,
                    color: ink
                )
            }
        }
    }

    private var caption: String {
        switch face {
        case .focus: pack.doingLine
        case .ripe: pack.card.name
        case .idle: pack.words.today
        }
    }
}

/// 桌面中的那張（乙）：上面是部落的窗，下面一條紙。
/// 還沒開始：左邊「今天」與點陣數字，右邊開始鈕。專注中：在做什麼、剩幾分、進度條。
struct WidgetMediumView: View {
    var pack: WidgetPack
    var face: WidgetFace
    var today: WidgetToday?
    var scene = WidgetSceneArt()

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: .zero) {
            window
            pack.inks.line.color.frame(height: WidgetTokens.stripLine)
            strip
        }
        .dynamicTypeSize(...WidgetTokens.largestType)
        .accessibilityElement(children: .contain)
    }

    /// 部落的窗：圖的下緣貼著紙條，一格一格放大、不糊。
    private var window: some View {
        Color.clear
            .overlay(alignment: .bottom) {
                if let art = colorScheme == .dark ? scene.dark : scene.light {
                    Image(uiImage: art)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFill()
                } else {
                    WidgetBareScene(inks: pack.inks)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }

    private var strip: some View {
        HStack(spacing: WidgetTokens.stripGap) {
            lead
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(pack.line(face, today: today))
            Spacer(minLength: .zero)
            trail
        }
        .padding(.horizontal, WidgetTokens.stripPad)
        .frame(height: WidgetTokens.stripTall)
        .frame(maxWidth: .infinity)
        .background(pack.inks.paper.color)
    }

    /// 左邊：上面一行小字，下面點陣數字。
    @ViewBuilder private var lead: some View {
        let ink = pack.inks.ink.color
        switch face {
        case let .focus(left, _):
            VStack(alignment: .leading, spacing: .zero) {
                small(pack.doingLine)
                WidgetCount(
                    digits: String(left),
                    unit: pack.words.minute,
                    cell: WidgetTokens.stripDigit,
                    color: ink
                )
            }
        case .ripe:
            VStack(alignment: .leading, spacing: .zero) {
                small(pack.card.name)
                Text(pack.words.ripe).font(WidgetTokens.unit).foregroundStyle(ink)
            }
        case .idle:
            VStack(alignment: .leading, spacing: .zero) {
                small(pack.words.today)
                if let today {
                    WidgetCount(
                        digits: today.digits,
                        unit: today.hasUnit ? pack.words.minute : "",
                        cell: WidgetTokens.stripDigit,
                        color: ink
                    )
                }
            }
        }
    }

    /// 右邊：專注中是進度條；還沒開始而且該放鈕才有開始鈕。
    @ViewBuilder private var trail: some View {
        switch face {
        case let .focus(_, part):
            WidgetBar(
                part: part,
                fill: pack.inks.bar.color,
                track: pack.inks.track.color,
                line: pack.inks.line.color,
                tall: WidgetTokens.barTall
            )
            .frame(maxWidth: WidgetTokens.barWide)
        case .ripe:
            EmptyView()
        case let .idle(starts):
            if starts {
                WidgetStartButton(pack: pack)
            }
        }
    }

    private func small(_ text: String) -> some View {
        Text(text)
            .font(WidgetTokens.label)
            .foregroundStyle(pack.inks.inkSub.color)
            .lineLimit(1)
            .minimumScaleFactor(WidgetTokens.smallestScale)
    }
}

/// 開始鈕：照現在選的標籤與長度開始，不開 app（StartNextIntent 由系統在 app 的行程裡跑）。
struct WidgetStartButton: View {
    var pack: WidgetPack

    var body: some View {
        Button(intent: StartNextIntent(typeId: pack.card.typeId)) {
            Text(pack.words.start)
                .font(WidgetTokens.unit)
                .foregroundStyle(pack.inks.onButton.color)
                .lineLimit(1)
                .minimumScaleFactor(WidgetTokens.smallestScale)
                .frame(width: WidgetTokens.buttonWide, height: WidgetTokens.buttonTall)
                .background(pack.inks.button.color)
                .overlay {
                    Rectangle()
                        .strokeBorder(pack.inks.line.color, lineWidth: WidgetTokens.stripLine)
                }
        }
        .buttonStyle(.plain)
    }
}

/// 部落的小圖還沒有時（app 更新後還沒開過、部落關著）：只畫天、地、一堆營火。
struct WidgetBareScene: View {
    var inks: WidgetInks

    var body: some View {
        GeometryReader { proxy in
            let sky = proxy.size.height * WidgetTokens.horizonShare
            ZStack(alignment: .bottom) {
                VStack(spacing: .zero) {
                    inks.sky.color.frame(height: sky)
                    inks.ridge.color.frame(height: WidgetTokens.stripLine)
                    inks.ground.color
                }
                WidgetFire(cell: WidgetTokens.bareFire, inks: inks.fire)
                    .padding(.bottom, WidgetTokens.bareFoot)
            }
        }
    }
}
