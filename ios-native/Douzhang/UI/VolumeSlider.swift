import SwiftUI

/// 音量軸：左小喇叭、右大喇叭，中間一條滑桿，拉到最左＝關（多米 2026-12-10：「聲音用調節音量軸」）。
/// 拉的途中只叫 onSlide（白噪音邊拉邊聽），放手才叫 onCommit 存：一路存會每一格都寫一次檔。
/// 旁白用上下滑調的那種沒有「拉」的過程，每一格直接存。
struct VolumeSlider: View {
    var value: Double
    var a11yLabel: String
    var onSlide: (Double?) -> Void = { _ in }
    var onCommit: (Double) -> Void

    /// 拉的途中手指下的值；放手後清掉，回去看存好的 value
    @State private var draft: Double?
    @State private var dragging = false

    var body: some View {
        let shown = draft ?? value
        HStack(spacing: Tokens.Space.m) {
            speaker("speaker.fill")
            Slider(value: binding(shown), in: 0 ... 1, step: Params.volumeStep) { isOn in
                dragging = isOn
                if !isOn {
                    finish()
                }
            }
            .tint(Tokens.Colors.accent)
            .accessibilityLabel(a11yLabel)
            .accessibilityValue(Words.volumeValue(shown))
            speaker("speaker.wave.3.fill")
        }
        .frame(minHeight: Tokens.Shape.tapMin)
    }

    private func binding(_ shown: Double) -> Binding<Double> {
        Binding(get: { shown }, set: { next in
            draft = next
            if dragging {
                onSlide(next)
            } else {
                finish()
            }
        })
    }

    private func finish() {
        guard let draft else { return }
        onCommit(draft)
        onSlide(nil)
        self.draft = nil
    }

    private func speaker(_ name: String) -> some View {
        Image(systemName: name)
            .font(Tokens.Fonts.caption)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .accessibilityHidden(true)
    }
}
