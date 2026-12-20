import SwiftUI

/// 收據上那顆番茄的框，往上送給拖曳那一層（BellPull）。
struct BellTomatoKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

private struct TomatoLiftedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 收據上那顆番茄被拿起來了：原位那顆先藏起來，畫面上是浮在最上層的那一顆
    var tomatoLifted: Bool {
        get { self[TomatoLiftedKey.self] }
        set { self[TomatoLiftedKey.self] = newValue }
    }
}

/// 掛在收據那顆番茄上：回報自己的框；被拿起來時藏起來（位子留著，收據不會動）。
struct BellTomatoSlot: ViewModifier {
    @Environment(\.tomatoLifted) private var lifted

    func body(content: Content) -> some View {
        content
            .opacity(lifted ? 0 : 1)
            .anchorPreference(key: BellTomatoKey.self, value: .bounds) { $0 }
    }
}

/// 有重量的收下（手感層 12-20）：鈴響頁那顆番茄可以往下拖。拖的時候有重量（往下只跟八成半、用彈簧跟手所以落後一點，
/// 左右與往上越拉越緊），越往下越接近它在番茄堆裡的大小；放開過了門檻就收下，沒過彈回原位。
/// 掛在收據那一塊上，浮著的番茄畫在捲動區外面：不會被收據裁掉，也不跟捲動搶手勢。
/// 「點收下」那顆鈕完全沒動；這一層讀屏略過，減少動態時整層不掛（不做位移動畫）。拖的途中不震，收下那一下照原本的。
struct BellPull: ViewModifier {
    var tint: TagTint
    /// 這顆多長：算它在番茄堆裡多大
    var minutes: Double
    var onKeep: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lifted = false
    @State private var dragging = false
    /// 番茄離開原位多遠（已經算過重量）
    @State private var pull = CGSize.zero

    func body(content: Content) -> some View {
        content
            .environment(\.tomatoLifted, lifted)
            .overlayPreferenceValue(BellTomatoKey.self) { anchor in
                GeometryReader { proxy in
                    if let anchor, !reduceMotion {
                        layer(home: proxy[anchor], area: proxy.frame(in: .global))
                    }
                }
                .accessibilityHidden(true)
            }
    }

    /// home 是番茄原位（這一塊的座標），area 是這一塊在螢幕上的框。
    /// 收據捲上去、番茄不在這一塊裡時不給拖：看不到的東西不該抓得到。
    @ViewBuilder
    private func layer(home: CGRect, area: CGRect) -> some View {
        if CGRect(origin: .zero, size: area.size).contains(home) {
            if lifted {
                TomatoView(tint: tint, size: home.width)
                    .scaleEffect(shrink(home))
                    .position(x: home.midX + pull.width, y: home.midY + pull.height)
                    .animation(Tokens.Motion.heft, value: pull)
                    .allowsHitTesting(false)
            }
            Color.clear
                .frame(width: home.width, height: home.height)
                .contentShape(Circle())
                // 手勢先掛、再擺位置：能抓的只有番茄那一圈，不是整塊收據
                .gesture(drag(home: home, area: area))
                .position(x: home.midX, y: home.midY)
            hint(area.size)
        }
    }

    /// 往下拉了幾成，就往番茄堆裡的大小靠幾成。
    private func shrink(_ home: CGRect) -> CGFloat {
        let piled = JarWorld(tuning: .standard).radiusFor(minutes: minutes) * 2
        let share = home.width > 0 ? min(1, CGFloat(piled) / home.width) : 1
        let done = Heft.progress(pulled: Double(pull.height), rule: Tokens.Heft.pull)
        return 1 - (1 - share) * CGFloat(done)
    }

    private func weighed(_ move: CGSize) -> CGSize {
        let rule = Tokens.Heft.pull
        let pulled = Heft.pull(x: Double(move.width), y: Double(move.height), rule: rule)
        return CGSize(width: pulled.x, height: pulled.y)
    }

    /// 一碰就拿起來（不等手指走一段）；放開時照拉了多遠、放手多快決定收不收。
    private func drag(home: CGRect, area: CGRect) -> some Gesture {
        DragGesture(minimumDistance: .zero)
            .onChanged { value in
                lifted = true
                dragging = true
                pull = weighed(value.translation)
            }
            .onEnded { value in
                dragging = false
                let pulled = Double(pull.height)
                let landing = Double(weighed(value.predictedEndTranslation).height)
                if Heft.letsGo(pulled: pulled, predicted: landing, rule: Tokens.Heft.pull) {
                    release(home: home, area: area, speed: Double(value.velocity.height))
                } else {
                    settle()
                }
            }
    }

    /// 過了門檻：當場收下（狀態立刻改，這一頁跟著換掉），放手的那顆交給下一個畫面接著往下掉。
    private func release(home: CGRect, area: CGRect, speed: Double) {
        let toss = Toss(
            x: Double(area.minX + home.midX + pull.width),
            y: Double(area.minY + home.midY + pull.height),
            size: Double(home.width * shrink(home)),
            speed: min(Tokens.Heft.tossMax, max(Tokens.Heft.tossMin, speed)),
            tint: tint,
            heldAt: ProcessInfo.processInfo.systemUptime
        )
        FeelCues.shared.hold(toss)
        onKeep()
    }

    /// 沒過門檻：彈回原位，停穩了換回收據上原本那顆。
    private func settle() {
        pull = .zero
        Task {
            try? await Task.sleep(for: .seconds(Tokens.Heft.settleTime))
            if !dragging {
                lifted = false
            }
        }
    }

    /// 拖的時候收據下緣那一句：還差一點，或放開就收下。
    private func hint(_ size: CGSize) -> some View {
        let ready = Heft.progress(pulled: Double(pull.height), rule: Tokens.Heft.pull) >= 1
        let shown = dragging && pull.height > Tokens.Heft.hintFrom
        return Text(ready ? Words.pullRelease : Words.pullMore)
            .font(Tokens.Fonts.chip)
            .foregroundStyle(Tokens.Colors.accentText)
            .padding(.horizontal, Tokens.Layout.cardPad)
            .frame(minHeight: Tokens.Shape.buttonCompact)
            .background(Tokens.Colors.soft, in: Capsule())
            .position(x: size.width / 2, y: size.height - Tokens.Shape.buttonCompact)
            .opacity(shown ? 1 : 0)
            .animation(Tokens.Motion.transition, value: shown)
            .allowsHitTesting(false)
    }
}
