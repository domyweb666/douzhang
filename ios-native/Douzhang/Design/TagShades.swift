import SwiftUI

/// 同色分深淺（Core/TagTint.swift）的調色：淺一階往白色混、深一階往描邊墨色混，淺色、深色模式兩個值各自混。
/// 番茄架方塊上的字照實際填色挑白字或深字，挑對比高的那個（對比都要過 4.5，TagShadeTests 驗）。
/// 中間亮度的色（例如 12-15 第一版低飽和的紅）白字、深字都差一點到 4.5，
/// 碰到就改用全黑字（白字、全黑字兩個裡面總有一個過 4.58）。現在兩組三階都用不到全黑。
extension Tokens.Tomato {
    /// 淺一階：往白色混這麼多（淺色、深色模式一樣）
    static let lighterMix = 0.45
    /// 深一階：往墨色混這麼多。深色模式的原色是中間偏亮的色，混到 0.25～0.5 之間白字深字都不到 4.5，
    /// 所以深色模式只混一點，還是配深字
    static let darkerMixLight = 0.35
    static let darkerMixDark = 0.2

    /// 方塊上的字至少要這個對比
    static let onBodyMin = 4.5
    /// 白字、深字都不到 onBodyMin 時的深字
    static let onBodyDeep = RGB(hex: 0x000000)

    /// 方塊上的字：白字、深字挑跟這個填色對比高的；兩個都不到 4.5 就在白字、全黑字裡挑
    static func onBody(on fill: RGB) -> RGB {
        let lightWins = fill.contrast(onBodyLight) >= fill.contrast(onBodyDark)
        let usual = lightWins ? onBodyLight : onBodyDark
        guard fill.contrast(usual) < onBodyMin else { return usual }
        return fill.contrast(onBodyLight) >= fill.contrast(onBodyDeep) ? onBodyLight : onBodyDeep
    }

    /// 標籤的番茄色，跟著深淺模式換（先建好的那份）
    static func fill(_ tint: TagTint) -> Color {
        tints.color(tint)
    }

    /// 只要一個色碼的地方（動態島、鎖定畫面）：dark 選深色模式那個值
    static func body(_ tint: TagTint, dark: Bool) -> RGB {
        tints.rgb(tint, dark: dark)
    }

    /// 番茄架的標籤色：低飽和那組（先建好的那份）
    static func mutedFill(_ tint: TagTint) -> Color {
        muted.color(tint)
    }

    /// 番茄架實心方塊上的字色：照低飽和那組的填色挑白字或深字
    static func onMuted(_ tint: TagTint) -> Color {
        muted.onBody(tint)
    }
}

extension TintPair {
    /// 第幾階：0 原色、1 淺一階、2 深一階（超過照三輪回）
    func shaded(_ step: Int) -> TintPair {
        let white = Tokens.Tomato.shine
        let ink = Tokens.Tomato.ink
        switch step % TagTint.steps {
        case 1:
            return mixed(1 - Tokens.Tomato.lighterMix, from: white)
        case 2:
            return TintPair(
                light: Grow.ripeColor(1 - Tokens.Tomato.darkerMixLight, unripe: ink, ripe: light),
                dark: Grow.ripeColor(1 - Tokens.Tomato.darkerMixDark, unripe: ink, ripe: dark)
            )
        default:
            return self
        }
    }

    /// 上面要放字時的字色：淺色、深色模式各自挑
    var onBody: TintPair {
        TintPair(light: Tokens.Tomato.onBody(on: light), dark: Tokens.Tomato.onBody(on: dark))
    }
}

extension RGB {
    /// 相對亮度（WCAG 2）
    var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// 兩個顏色的對比（1～21）
    func contrast(_ other: RGB) -> Double {
        let lighter = max(luminance, other.luminance)
        let darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
