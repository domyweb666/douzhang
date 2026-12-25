import SwiftUI

/// 鎖定畫面圓的那張。系統只給單色：營火照濃淡畫，字用系統的主色。
/// 還沒開始：營火＋今天多久。專注中：一圈進度＋剩幾分。
struct WidgetCircleView: View {
    var pack: WidgetPack
    var face: WidgetFace
    var today: WidgetToday?

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .dynamicTypeSize(...WidgetTokens.largestType)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(pack.line(face, today: today))
    }

    @ViewBuilder private var content: some View {
        switch face {
        case let .focus(left, part):
            ZStack {
                ring(part)
                VStack(spacing: .zero) {
                    WidgetDigits(
                        text: String(left),
                        cell: WidgetTokens.circleLeft,
                        color: .primary
                    )
                    Text(pack.words.minute).font(WidgetTokens.lockSub)
                }
            }
        case .ripe:
            VStack(spacing: WidgetTokens.unitGap) {
                WidgetFire(cell: WidgetTokens.circleFire)
                Text(pack.words.ripe).font(WidgetTokens.lockSub).lineLimit(1)
            }
        case .idle:
            VStack(spacing: WidgetTokens.unitGap) {
                WidgetFire(cell: WidgetTokens.circleFire)
                if let today {
                    WidgetDigits(
                        text: today.digits,
                        cell: WidgetTokens.circleDigit,
                        color: .primary
                    )
                }
            }
        }
    }

    /// 一圈進度：從正上方順時針走。
    private func ring(_ part: Double) -> some View {
        let wide = WidgetTokens.ringWide
        return ZStack {
            Circle().stroke(Color.primary.opacity(WidgetTokens.faint), lineWidth: wide)
            Circle()
                .trim(from: 0, to: min(1, max(0, part)))
                .stroke(Color.primary, lineWidth: wide)
                .rotationEffect(WidgetTokens.ringStart)
        }
        .padding(wide / 2)
    }
}

/// 鎖定畫面長的那張：左邊營火，右邊三行。
/// 還沒開始：今天、多久、幾趟。專注中：在做什麼、剩幾分、進度條。
struct WidgetRectView: View {
    var pack: WidgetPack
    var face: WidgetFace
    var today: WidgetToday?

    var body: some View {
        HStack(spacing: WidgetTokens.rectGap) {
            WidgetFire(cell: WidgetTokens.rectFire)
            VStack(alignment: .leading, spacing: .zero) {
                lines
            }
            Spacer(minLength: .zero)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dynamicTypeSize(...WidgetTokens.largestType)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pack.line(face, today: today))
    }

    @ViewBuilder private var lines: some View {
        switch face {
        case let .focus(left, part):
            // 在做什麼是使用者打的字：手機鎖著時照系統的設定遮起來
            sub(pack.doingLine).privacySensitive()
            head(pack.leftLine(left))
            WidgetBar(
                part: part,
                fill: .primary,
                track: Color.primary.opacity(WidgetTokens.faint),
                line: nil,
                tall: WidgetTokens.rectBar
            )
            .frame(width: WidgetTokens.rectBarWide)
        case .ripe:
            sub(pack.card.name)
            head(pack.words.ripe)
        case .idle:
            sub(pack.words.today)
            head(today?.long ?? pack.words.appName)
            if let today {
                sub(today.trips)
            }
        }
    }

    private func head(_ text: String) -> some View {
        Text(text)
            .font(WidgetTokens.lockHead)
            .lineLimit(1)
            .minimumScaleFactor(WidgetTokens.smallestScale)
    }

    private func sub(_ text: String) -> some View {
        Text(text)
            .font(WidgetTokens.lockSub)
            .opacity(WidgetTokens.soft)
            .lineLimit(1)
            .minimumScaleFactor(WidgetTokens.smallestScale)
    }
}

/// 鎖定畫面時間上面那一行：只有一句話。
struct WidgetInlineView: View {
    var pack: WidgetPack
    var face: WidgetFace
    var today: WidgetToday?

    var body: some View {
        // 專注中這一句帶著在做什麼（使用者打的字）：手機鎖著時照系統的設定遮起來
        Text(pack.line(face, today: today))
            .privacySensitive(face.isFocus)
    }
}
