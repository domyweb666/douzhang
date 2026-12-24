import SwiftUI

/// 按下的回饋（照 Domy）：縮一點；開了「減少動態」就改成變淡。
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .scaleEffect(pressed && !reduceMotion ? Tokens.Motion.pressScale : 1)
            .opacity(pressed && reduceMotion ? Tokens.Opacity.pressed : 1)
            .animation(Tokens.Motion.press, value: pressed)
    }
}

/// 按下只變淡（文字鈕、半頁裡的列）。
struct FadeStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? Tokens.Opacity.pressed : 1)
    }
}

/// 滿版的大按鈕。主要的＝主按鈕（主題色的底），每個畫面只出現一次；second＝紙鈕。
/// 按了不震：震動只留給有意義的那幾刻（收下、拿掉東西、出錯），由 RootView 統一發。
/// 介面改版 DD3：長相換成像素按鈕（PixelButtonStyle 的 main／paper），沒有圓角，
/// 按下整顆往下沉、不補間（比原本縮小的那一下還早到）。名字、參數、預設值都沒變。
/// 字放不下會換成兩行，不切掉；兩行還在按鈕原本的高度裡。
struct BigButton: View {
    var label: String
    var second = false
    var disabled = false
    /// 正在等：不能按，可是字是說明（正在讀價格、購買中），要讀得清楚
    var waiting = false
    var action: () -> Void

    /// 等的時候用次要的字色（比按不下去的淡字清楚）；其他跟像素按鈕自己的一樣
    private var foreground: Color {
        if waiting {
            return Tokens.Pixel.inkSub
        }
        if disabled {
            return Tokens.Pixel.dimLabel
        }
        return second ? Tokens.Pixel.ink : Tokens.Pixel.onMain
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .lineLimit(2)
                .foregroundStyle(foreground)
                .padding(.horizontal, Tokens.Layout.item)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle(look: second ? .paper : .main, size: .big))
        .disabled(disabled || waiting)
    }
}

/// 文字鈕的四種口氣：產品色（可點的連結）、一般字色（跟主要動作並列的選擇）、
/// 次要色（退讓的動作）、紅字（只有清空與刪除）。
enum TextTone {
    case accent, plain, secondary, danger
}

/// 文字鈕：沒有框，至少 44pt 高。flush＝貼齊左邊，不加左右內距。
/// 介面改版 DD3：字換成像素介面的粗字與字色（四種口氣都一樣粗，靠顏色分）。
struct TextButton: View {
    var label: String
    var tone = TextTone.accent
    var flush = false
    var a11yLabel: String?
    var action: () -> Void

    private var color: Color {
        switch tone {
        case .accent: Tokens.Pixel.main
        case .plain: Tokens.Pixel.ink
        case .secondary: Tokens.Pixel.inkSub
        case .danger: Tokens.Pixel.danger
        }
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(color)
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.horizontal, flush ? .zero : Tokens.Space.m)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(a11yLabel ?? label)
    }
}

/// 小顆的主按鈕（紀錄空狀態的鈕）：寬度跟著字。介面改版 DD3 換成像素按鈕。
struct CompactButton: View {
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .lineLimit(1)
                .padding(.horizontal, Tokens.Space.card)
        }
        .buttonStyle(PixelButtonStyle(look: .main, size: .mid))
    }
}

/// 小顆的牌子鈕，高度夠手指按（整頁部落最上面那一排、東西清單的「關閉」）。danger＝紅字。
/// 介面改版 DD3：淡底膠囊換成像素框的牌子（跟首頁最上面那一排同一種），按下變淡。
struct SoftPill: View {
    var label: String
    var a11yLabel: String
    var danger = false
    var action: () -> Void

    var body: some View {
        PixelPlate(action: action, label: {
            Text(label)
                .foregroundStyle(danger ? Tokens.Pixel.danger : Tokens.Pixel.ink)
        })
        .accessibilityLabel(a11yLabel)
    }
}
