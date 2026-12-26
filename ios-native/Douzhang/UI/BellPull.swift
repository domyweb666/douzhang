import SwiftUI

/// 鈴響時可以往下拖的那一顆：標籤色塊加點陣的大數字（+N，沒有就是這趟的長度）。
struct BellToken: Equatable {
    var text: String
    var tint: TagTint
}

/// 那一顆的長相。原位、拖著、收下之後往下掉，三個地方畫同一個。
struct BellTokenView: View {
    var token: BellToken

    var body: some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelSwatch(
                color: Tokens.Tomato.fill(token.tint),
                size: Tokens.Pixel.swatchBig,
                edge: Tokens.Pixel.unit
            )
            PixelDigits(text: token.text, cell: Tokens.Pixel.digitBig)
        }
        .fixedSize()
    }
}

/// 那一顆原位的框與內容，一起往上送給拖曳那一層（BellPull）。
struct BellGrip {
    var anchor: Anchor<CGRect>
    var token: BellToken
}

struct BellGripKey: PreferenceKey {
    static let defaultValue: BellGrip? = nil

    static func reduce(value: inout BellGrip?, nextValue: () -> BellGrip?) {
        value = value ?? nextValue()
    }
}

private struct TokenLiftedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 那一顆被拿起來了：原位的先藏起來，畫面上是浮在最上層的那一個
    var tokenLifted: Bool {
        get { self[TokenLiftedKey.self] }
        set { self[TokenLiftedKey.self] = newValue }
    }
}

/// 掛在原位那一顆上：回報自己的框與內容；被拿起來時藏起來（位子留著，旁邊的字不會動）。
struct BellTokenSlot: ViewModifier {
    var token: BellToken
    @Environment(\.tokenLifted) private var lifted

    func body(content: Content) -> some View {
        content
            .opacity(lifted ? 0 : 1)
            // 按鈕收下的物資從這裡往下掉（TribeDesk.beginKneel）
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                FeelCues.shared.token = frame
            }
            .onChange(of: token, initial: true) { _, now in
                FeelCues.shared.face = now
            }
            .anchorPreference(key: BellGripKey.self, value: .bounds) { anchor in
                BellGrip(anchor: anchor, token: token)
            }
    }
}

/// 有重量的收下（手感層 12-20）：鈴響時的大數字可以往下拖。拖的時候有重量（往下只跟八成半、用彈簧跟手所以落後一點，
/// 左右與往上越拉越緊）；放開過了門檻就收下，沒過彈回原位。
/// 掛在整個 HomePage 外面，浮著的那一顆才蓋得過場景與土層。計時中也掛著，用 isOn 關掉，
/// 不能用 if 包：場景會跟著重建，響的那一刻就跳了。
/// 「收下」那顆鈕完全沒動；這一層讀屏略過，減少動態時整層不掛（不做位移動畫）。拖的途中不震，收下那一下照原本的。
struct BellPull: ViewModifier {
    var isOn: Bool
    var onKeep: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lifted = false
    @State private var dragging = false
    /// 離開原位多遠（已經算過重量）
    @State private var pull = CGSize.zero

    func body(content: Content) -> some View {
        content
            .environment(\.tokenLifted, lifted)
            .overlayPreferenceValue(BellGripKey.self) { grip in
                GeometryReader { proxy in
                    if isOn, let grip, !reduceMotion {
                        layer(
                            grip.token,
                            home: proxy[grip.anchor],
                            area: proxy.frame(in: .global)
                        )
                    }
                }
                .accessibilityHidden(true)
            }
            // 拖到一半按了「再做」：這一層還掛著，不歸零的話下次響時原位那一顆會是藏著的
            .onChange(of: isOn) { _, _ in
                lifted = false
                dragging = false
                pull = .zero
            }
    }

    /// home 是原位（這一頁的座標），area 是這一頁在螢幕上的框。
    @ViewBuilder
    private func layer(_ token: BellToken, home: CGRect, area: CGRect) -> some View {
        hint(home)
        if lifted {
            BellTokenView(token: token)
                .position(x: home.midX + pull.width, y: home.midY + pull.height)
                .animation(Tokens.Motion.heft, value: pull)
                .allowsHitTesting(false)
        }
        Color.clear
            .frame(width: home.width, height: home.height)
            .contentShape(Rectangle())
            // 手勢先掛、再擺位置：能抓的只有那一顆，不是整頁
            .gesture(drag(token, home: home, area: area))
            .position(x: home.midX, y: home.midY)
    }

    private func weighed(_ move: CGSize) -> CGSize {
        let rule = Tokens.Heft.pull
        let pulled = Heft.pull(x: Double(move.width), y: Double(move.height), rule: rule)
        return CGSize(width: pulled.x, height: pulled.y)
    }

    /// 一碰就拿起來（不等手指走一段）；放開時照拉了多遠、放手多快決定收不收。
    private func drag(_ token: BellToken, home: CGRect, area: CGRect) -> some Gesture {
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
                    let shift = home.offsetBy(dx: pull.width, dy: pull.height)
                    release(
                        token,
                        from: shift.offsetBy(dx: area.minX, dy: area.minY),
                        speed: Double(value.velocity.height)
                    )
                } else {
                    settle()
                }
            }
    }

    /// 過了門檻：當場收下（狀態立刻改，這一頁跟著換掉），放手的那一顆從這裡接著往下掉（PixelTokenLayer）。
    private func release(_ token: BellToken, from frame: CGRect, speed: Double) {
        let toss = Toss(
            frame: frame,
            speed: min(Tokens.Heft.tossMax, max(Tokens.Heft.tossMin, speed)),
            token: token,
            heldAt: ProcessInfo.processInfo.systemUptime
        )
        FeelCues.shared.hold(toss)
        onKeep()
    }

    /// 沒過門檻：彈回原位，停穩了換回原本那一顆。
    private func settle() {
        pull = .zero
        Task {
            try? await Task.sleep(for: .seconds(Tokens.Heft.settleTime))
            if !dragging {
                lifted = false
            }
        }
    }

    /// 拖的時候那一句：還差一點，或放開就收下。蓋在標題那一行：在手指上面，拖著的那一顆也碰不到它。
    private func hint(_ home: CGRect) -> some View {
        let ready = Heft.progress(pulled: Double(pull.height), rule: Tokens.Heft.pull) >= 1
        let shown = dragging && pull.height > Tokens.Heft.hintFrom
        return Text(ready ? Words.pullRelease : Words.pullMore)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.ink)
            .padding(.horizontal, Tokens.Layout.cardPad)
            .frame(minHeight: Tokens.Shape.buttonCompact)
            .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
            // 這一層在 HomePage 外面，字級上限要自己再給一次
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .position(x: home.midX, y: home.minY - Tokens.Heft.hintLift)
            .opacity(shown ? 1 : 0)
            .animation(Tokens.Motion.transition, value: shown)
            .allowsHitTesting(false)
    }
}
