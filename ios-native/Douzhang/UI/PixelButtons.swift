import SwiftUI

/// 像素按鈕的三種底。按不下去時三種都畫成灰鈕（暗階的紙、淡字），不用紅字。
enum PixelButtonLook {
    /// 主按鈕：主題色的底、上緣一條亮線、粗字。一頁只出現一顆
    case main
    /// 紙鈕：亮階的紙，第二顆按鈕
    case paper
    /// 土層上的小鈕：中階的紙
    case deck
}

/// 三種大小：差在線多粗、凸起多高、最少多高、字多大。
enum PixelButtonSize {
    /// 主按鈕與土層上的鈕
    case big
    /// 面板與半頁裡的鈕
    case mid
    /// 清單一列裡的小鈕：線細一階，沒有亮線
    case small

    var unit: CGFloat {
        self == .small ? Tokens.Pixel.unitSmall : Tokens.Pixel.unit
    }

    var depth: CGFloat {
        switch self {
        case .big: Tokens.Pixel.depthBig
        case .mid: Tokens.Pixel.depthMid
        case .small: Tokens.Pixel.depthSmall
        }
    }

    /// 線裡面那塊最少多高
    var tall: CGFloat {
        switch self {
        case .big: Tokens.Pixel.buttonBig
        case .mid: Tokens.Pixel.buttonMid
        case .small: Tokens.Pixel.buttonSmall
        }
    }

    var font: Font {
        self == .big ? Tokens.Pixel.fontBig : Tokens.Pixel.fontMid
    }
}

/// 像素按鈕的樣子與按下的回饋：凸起收掉、整顆往下移同樣的距離（取代 PressStyle 的縮小）。
/// 不補間，手指一碰就到位；位移只有幾點，開了「減少動態」也照樣沉下去，才看得出按到了。
/// 放在捲動區裡時，那一頁要在內容後面墊 PromptTouches，不然按下會晚 0.15 秒才到。
/// 多寬由 label 決定：滿版的加 frame(maxWidth: .infinity)（或直接用 PixelButton），固定寬的給 frame(width:)。
/// 點擊範圍是整顆（含線與凸起）；三種大小線裡面都至少 44 點高。字級跟著系統放大，放不下會換行、整顆長高。
struct PixelButtonStyle: ButtonStyle {
    var look = PixelButtonLook.main
    var size = PixelButtonSize.big

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size.font)
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .frame(minHeight: size.tall)
            .pixelFrame(
                fill: fill,
                unit: size.unit,
                depth: size.depth,
                sunk: configuration.isPressed,
                glint: glint
            )
            .contentShape(Rectangle())
    }

    private var fill: Color {
        guard isEnabled else { return Tokens.Pixel.parchLo }
        switch look {
        case .main: return Tokens.Pixel.main
        case .paper: return Tokens.Pixel.parchHi
        case .deck: return Tokens.Pixel.parch
        }
    }

    private var ink: Color {
        guard isEnabled else { return Tokens.Pixel.dimLabel }
        return look == .main ? Tokens.Pixel.onMain : Tokens.Pixel.ink
    }

    private var glint: Color? {
        isEnabled && look == .main && size != .small ? Tokens.Pixel.mainHi : nil
    }
}

/// 滿版的像素按鈕（對到原本的 BigButton）。按了不震：震動只留給有意義的那幾刻，由 RootView 統一發。
struct PixelButton: View {
    var label: String
    var look = PixelButtonLook.main
    var size = PixelButtonSize.big
    var disabled = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label).frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle(look: look, size: size))
        .disabled(disabled)
    }
}

/// 字鈕：沒有框，次要的字色、粗字，至少 44 點見方。按下只變淡。
struct PixelTextStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .padding(.horizontal, Tokens.Space.xs)
            .frame(minWidth: Tokens.Shape.tapMin, minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? Tokens.Opacity.pressed : 1)
    }
}
