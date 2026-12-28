import SwiftUI

/// 主按鈕：金色的像素鈕，下面留一行說為什麼按不下去、上一下為什麼沒做成。
/// 送出去到手機回話之前寫「等一下」，手機說做好了畫面才換。
struct WatchAction: View {
    let label: String
    let action: () -> Void

    @Environment(WristPhone.self) private var phone

    private var isWaiting: Bool {
        phone.doing != nil
    }

    private var line: String? {
        phone.isFar ? WristWords.far : phone.problem
    }

    var body: some View {
        VStack(spacing: WatchTokens.tight) {
            Button(isWaiting ? WristWords.sending : label, action: action)
                .buttonStyle(WatchGoldStyle())
                .disabled(!phone.isNear || isWaiting)
            if let line {
                Text(line)
                    .font(WatchTokens.note)
                    .foregroundStyle(WatchTokens.inkSub)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

/// 金色那塊：外框四邊各一條、四個角空著，下緣厚一點，上緣一條亮邊（跟鎖定卡片的開始鈕同一種畫法）。
struct WatchGoldStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let edge = WatchTokens.edge
        configuration.label
            .font(WatchTokens.button)
            .foregroundStyle(WatchTokens.onGold)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: WatchTokens.touch)
            .background(alignment: .top) { WatchTokens.goldLit.frame(height: edge) }
            .background(WatchTokens.gold)
            .background { WatchTokens.line.padding(.horizontal, -edge) }
            .background {
                WatchTokens.line
                    .padding(.top, -edge)
                    .padding(.bottom, -(edge + WatchTokens.depth))
            }
            .padding(edge)
            .padding(.bottom, WatchTokens.depth)
            .opacity(isEnabled ? 1 : WatchTokens.off)
            .opacity(configuration.isPressed ? WatchTokens.pressed : 1)
            .contentShape(Rectangle())
    }
}

/// 選標籤的那一列：深一階的底，選著的外面一圈金。
struct WatchPlainStyle: ButtonStyle {
    var isPicked = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, WatchTokens.gap)
            .frame(maxWidth: .infinity, minHeight: WatchTokens.touch)
            .background(WatchTokens.ground)
            .overlay {
                Rectangle().strokeBorder(
                    isPicked ? WatchTokens.gold : WatchTokens.track,
                    lineWidth: WatchTokens.swatchEdge
                )
            }
            .opacity(configuration.isPressed ? WatchTokens.pressed : 1)
            .contentShape(Rectangle())
    }
}

/// 色塊、標籤名，右邊多長（空的就不寫）。
struct WatchTagLine: View {
    let tag: WristTag
    let tail: String

    var body: some View {
        HStack(spacing: WatchTokens.gap) {
            WatchTokens.color(tag.tint)
                .frame(width: WatchTokens.swatch, height: WatchTokens.swatch)
                .padding(WatchTokens.swatchEdge)
                .background(WatchTokens.line)
            Text(tag.name)
                .font(WatchTokens.tag)
                .foregroundStyle(WatchTokens.ink)
                .lineLimit(1)
                .minimumScaleFactor(WatchTokens.smallestScale)
            if !tail.isEmpty {
                Spacer(minLength: .zero)
                Text(tail)
                    .font(WatchTokens.note)
                    .foregroundStyle(WatchTokens.inkSub)
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tail.isEmpty ? tag.name : WristWords.tagA11y(tag.name, len: tail))
    }
}

/// 倒數的點陣數字。螢幕變暗時系統一分鐘才重畫一次，只寫還剩幾分，不留一個停住的秒數。
struct WatchClock: View {
    let span: WristSpan
    let time: Millis
    let isDim: Bool

    private var left: Millis {
        WristText.left(span, at: time)
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: WatchTokens.tight) {
            if isDim {
                WidgetDigits(
                    text: "\(WristText.minutes(left))",
                    cell: WatchTokens.digit,
                    color: WatchTokens.ink
                )
                Text(WristWords.minuteUnit)
                    .font(WatchTokens.unit)
                    .foregroundStyle(WatchTokens.ink)
            } else {
                let text = WristText.clock(left)
                let isLong = text.count >= WatchTokens.digitLongFrom
                WidgetDigits(
                    text: text,
                    cell: isLong ? WatchTokens.digitSmall : WatchTokens.digit,
                    color: WatchTokens.ink
                )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            WristWords.leftA11y(WristWords.resting, minutes: WristText.minutes(left))
        )
    }
}

/// 方的進度條，外面一圈線。
struct WatchBar: View {
    let part: Double

    @Environment(\.watchRoom) private var room

    var body: some View {
        if room != .bare {
            bar
        }
    }

    private var bar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                WatchTokens.track
                WatchTokens.gold.frame(width: proxy.size.width * part)
            }
        }
        .frame(height: WatchTokens.bar)
        .padding(WatchTokens.swatchEdge)
        .background(WatchTokens.line)
        .accessibilityHidden(true)
    }
}

/// 兩個村民圍著營火，下面一條地面。火一秒換一拍（跟著倒數一起重畫，不另外跑動畫）；
/// 開了減少動態、螢幕變暗就不動。
struct WatchCamp: View {
    let cheers: Bool
    let time: Millis

    @Environment(\.accessibilityReduceMotion) private var isStill
    @Environment(\.watchRoom) private var room

    private var isAlt: Bool {
        !isStill && (time / WristLimit.msPerSecond).rounded()
            .truncatingRemainder(dividingBy: 2) == 1
    }

    var body: some View {
        if room != .bare {
            camp
        }
    }

    private var camp: some View {
        let grid = LiveCampGrid.self
        let isSmall = room == .small
        let folk = isSmall ? WatchTokens.folkSmall : WatchTokens.folk
        let fire = isSmall ? WatchTokens.fireSmall : WatchTokens.fire
        return VStack(spacing: .zero) {
            HStack(alignment: .bottom, spacing: WatchTokens.campGap) {
                WatchSprite(rows: cheers ? grid.villagerRaise : grid.villager, cell: folk)
                WatchSprite(rows: isAlt ? grid.fireAlt : grid.fire, cell: fire)
                WatchSprite(rows: cheers ? grid.farmerRaise : grid.farmer, cell: folk)
            }
            WatchTokens.track.frame(height: WatchTokens.groundTall)
        }
        .accessibilityHidden(true)
    }
}

/// 待機的營火。
struct WatchFire: View {
    @Environment(\.watchRoom) private var room

    var body: some View {
        if room != .bare {
            WatchSprite(
                rows: LogoFireGrid.lit,
                cell: room == .small ? WatchTokens.fireSmall : WatchTokens.fire
            )
        }
    }
}

/// 一張格子圖，照 NightInks.camp 上色。
struct WatchSprite: View {
    let rows: [String]
    let cell: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let side = WidgetGridMath.snapped(cell, scale: displayScale)
        ZStack {
            ForEach(WidgetGridMath.keys(rows), id: \.self) { key in
                WidgetCells(rows: rows, keys: [key])
                    .fill(
                        NightInks.camp[key].map(WatchTokens.color) ?? .clear,
                        style: FillStyle(antialiased: false)
                    )
            }
        }
        .frame(
            width: CGFloat(WidgetGridMath.width(rows)) * side,
            height: CGFloat(rows.count) * side
        )
        .accessibilityHidden(true)
    }
}
