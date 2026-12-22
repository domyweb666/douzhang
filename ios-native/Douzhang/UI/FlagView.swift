import SwiftUI

/// 部落的小旗：標籤、紀錄、計時中的主角都是它（12-23 起取代原本的番茄）。
/// 一格一個字，T 是標籤色、t 是壓深的標籤色，其他字查 Tokens.TribeArt.palette。
/// 小圖 12×12 格，給一行字旁邊用；大圖 24×24 格，給計時環、收據上緣這種大的用。
enum FlagArt {
    static let small = PixelSprite([
        "..d.........",
        "..bkkkkkkkk.",
        "..bTTTTTTTTk",
        "..bTTTTTTTk.",
        "..bTTTTTTk..",
        "..bTTTTTTTk.",
        "..bttttttttk",
        "..bkkkkkkkk.",
        "..b.........",
        "..b.........",
        "..b.........",
        ".BBB........",
    ])

    static let large = PixelSprite([
        "...dd...................",
        "..kdMkkkk.....kkkkk.....",
        "..kbBTTTTkkkkkTTTTTkkk..",
        "..kbBTTTTTTTTTTTTTTTTTk.",
        "..kbBTTTTTTtTTTTTTTTTk..",
        "..kbBTTTTTTtTTTTTTTTk...",
        "..kbBTTTTTTtTTTTTTkk....",
        "..kbBTTTTTTtTTTTTk......",
        "..kbBTTTTTTtTTTTTTk.....",
        "..kbBTTTTTTtTTTTTTTk....",
        "..kbBttttTTtTTtttttk....",
        "..kbBtttttttttttttttk...",
        "..kbBttttttttttttttttk..",
        "..kbBkkkktttttkkkkktttk.",
        "..kbBk...kkkkk.....kkk..",
        "..kbBk..................",
        "..kbBk..................",
        "..kbBk..................",
        "..kbBk..................",
        "..kbBk..................",
        "..kbBk..................",
        ".kkbBkk.................",
        "kggbBgGk................",
        "kkkkkkkk................",
    ])

    /// 這麼大的框用哪一張
    static func sprite(_ size: CGFloat) -> PixelSprite {
        size >= Tokens.Flag.largeFrom ? large : small
    }

    /// 圖放在這麼大的方塊正中間：左上角在哪、一格多大（螢幕像素）。一格一定是整數，才不會有縫
    static func spot(_ sprite: PixelSprite, size: CGSize, displayScale: CGFloat) -> PixelSpot {
        let widthPx = Int((size.width * displayScale).rounded())
        let heightPx = Int((size.height * displayScale).rounded())
        let most = max(1, sprite.width, sprite.height)
        let unit = max(1, min(widthPx, heightPx) / most)
        return PixelSpot(
            x: (widthPx - sprite.width * unit) / 2,
            y: (heightPx - sprite.height * unit) / 2,
            unit: unit
        )
    }
}

/// 一面旗。純裝飾，讀屏略過。
struct FlagView: View {
    /// 旗面的顏色：淺色、深色外觀各一個
    var cloth: TintPair
    var size: CGFloat

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    /// 兩種外觀同一個顏色（計時中的綠黃紅）
    init(fill: RGB, size: CGFloat) {
        cloth = TintPair(light: fill, dark: fill)
        self.size = size
    }

    /// 標籤色（鮮豔那組）
    init(color: TomatoColor, size: CGFloat) {
        self.init(tint: TagTint(color: color), size: size)
    }

    /// 某個標籤的旗：同色的第二、第三個標籤分淺一階、深一階（Core/TagTint.swift）
    init(tint: TagTint, size: CGFloat) {
        cloth = Tokens.Tomato.tints.pair(tint)
        self.size = size
    }

    var body: some View {
        let dark = colorScheme == .dark
        let sprite = FlagArt.sprite(size)
        let inks = PixelInks.dyed(cloth.rgb(dark: dark), dark: dark)
        let scale = displayScale
        Canvas { context, canvasSize in
            let spot = FlagArt.spot(sprite, size: canvasSize, displayScale: scale)
            PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 計時中慢慢變大的那面：每一格直接從時間算大小，不用動畫補，所以回前景、換到聚焦模式都不會追一段。
/// 位子固定是走完時的大小、整面等比縮放：改 frame 會每次對到像素，一格一格跳。
/// 再做一下的那段已經走完了，減少動態時也不變大：都固定最大，不必每格重算。
struct GrowingFlag: View {
    var run: FocusRun
    var fill: RGB
    /// 走完時的大小
    var size: CGFloat
    /// 畫面時鐘
    var now: Millis

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let still = reduceMotion || run.flowed
        // 最後一分鐘輕輕脈動、不出聲（手感層 12-20）；再做一下的那段快到點也一樣。減少動態時不動
        let pulsing = !reduceMotion && Heft.pulses(run, now: now, rule: Tokens.Heft.pulse)
        // 只在背景停：回前景的過場（inactive）就要開始算，露出來的第一格才是對的大小
        let paused = (still && !pulsing) || scenePhase == .background
        let gap = pulsing ? Tokens.Heft.pulseRedraw : Grow.redraw(run)
        TimelineView(.animation(minimumInterval: gap, paused: paused)) { timeline in
            FlagView(fill: fill, size: size)
                .scaleEffect(scale(at: timeline.date, still: still, pulsing: pulsing))
        }
    }

    /// 兩個時刻取晚的：TimelineView 停著的時候它的時刻會留在過去，旗子不能縮回去。
    private func scale(at frame: Date, still: Bool, pulsing: Bool) -> CGFloat {
        let time = max(now, frame.timeIntervalSince1970 * Params.msPerSecond)
        let grown = still ? 1 : Grow.scale(Grow.progress(.focus(run), now: time))
        let beat = pulsing ? Heft.pulse(run, now: time, rule: Tokens.Heft.pulse) : 0
        return CGFloat(grown * (1 + beat))
    }
}
