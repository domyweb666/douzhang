import SwiftUI

/// 色塊：標籤色的正方形，外面一圈線（不缺角）。取代旗子當標籤的記號。
/// size 是線裡面的邊長。純裝飾，讀屏略過（旁邊有字）。
struct PixelSwatch: View {
    var color: Color
    var size = Tokens.Pixel.swatch
    var edge = Tokens.Pixel.unitSmall

    var body: some View {
        color
            .frame(width: size, height: size)
            .padding(edge)
            .background(Tokens.Pixel.line)
            .accessibilityHidden(true)
    }
}

/// 像素開關：細線的像素框（開是主題色、關是暗階的紙），裡面一顆亮階的方塊靠右或靠左。切換不補間。
/// 看起來 48×26，點擊範圍補到 44 點見方。
/// 讀屏當成系統的開關：念 label 與現在開著還是關著、點兩下切換，所以不用自己寫「開」「關」兩個字。
struct PixelToggle: View {
    var label: String
    var isOn: Bool
    var onChange: (Bool) -> Void

    var body: some View {
        Button {
            onChange(!isOn)
        } label: {
            knob
                .padding(.horizontal, Tokens.Pixel.toggleInset - Tokens.Pixel.unitSmall)
                .frame(
                    width: Tokens.Pixel.toggleWide,
                    height: Tokens.Pixel.toggleTall,
                    alignment: isOn ? .trailing : .leading
                )
                .pixelFrame(
                    fill: isOn ? Tokens.Pixel.main : Tokens.Pixel.parchLo,
                    unit: Tokens.Pixel.unitSmall
                )
                .frame(minWidth: Tokens.Shape.tapMin, minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityRepresentation {
            Toggle(label, isOn: Binding(get: { isOn }, set: onChange))
        }
    }

    /// 裡面那顆：亮階的方塊，外面一圈線
    private var knob: some View {
        Tokens.Pixel.parchHi
            .frame(width: Tokens.Pixel.toggleKnob, height: Tokens.Pixel.toggleKnob)
            .padding(Tokens.Pixel.unitSmall)
            .background(Tokens.Pixel.line)
    }
}
